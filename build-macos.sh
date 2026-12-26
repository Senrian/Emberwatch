#!/bin/bash
# Godot 4.8 stable, official macOS export template and Apple command line tools.
set -euo pipefail
cd "$(dirname "$0")"
engine="${GODOT:-godot}"
output="${1:-../Emberwatch-macOS}"
mkdir -p "$output"
output="$(cd "$output" && pwd -P)"
case "$output/" in "$PWD/"*) echo "Choose an output directory outside the project." >&2; exit 1 ;; esac
package="$output/Emberwatch-v2.8-macOS"
binary="$package/余烬防线.app"
archive="$package.zip"
logs="$output/logs"
mkdir -p "$package" "$logs"

run_engine() {
    local name="$1"
    shift
    local log="$logs/$name.log"
    if ! "$engine" --headless --path "$PWD" "$@" >"$log" 2>&1 || grep -Eq '^(SCRIPT |SHADER )?ERROR:' "$log"; then
        tail -40 "$log" >&2
        echo "Check $log" >&2
        exit 1
    fi
}

run_engine import --editor --import
for suite in ${EMBERWATCH_SUITES:-islands wtests dispatch}; do
    run_engine "$suite" --fixed-fps 60 --quit-after 9000 -- --verify="$suite"
    grep -E '^([A-Z]+_)?TESTS_COMPLETE [1-9][0-9]* failures 0$' "$logs/$suite.log"
done
run_engine export --export-release macOS "$binary"
for file in 玩法说明.txt CREDITS.txt GODOT-LICENSES.txt; do
    cp "$file" "$package/"
done

executable="$binary/Contents/MacOS/余烬防线"
lipo "$executable" -verify_arch arm64 x86_64
codesign --verify --deep --strict "$binary"
"$executable" --headless --fixed-fps 60 --quit-after 9000 -- --verify=islands >"$logs/packaged.log" 2>&1
if grep -Eq '^(SCRIPT |SHADER )?ERROR:' "$logs/packaged.log"; then
    echo "Check $logs/packaged.log" >&2
    exit 1
fi
grep -E '^ISLAND_TESTS_COMPLETE [1-9][0-9]* failures 0$' "$logs/packaged.log"
ditto -c -k --keepParent --norsrc "$package" "$archive"
(cd "$output" && shasum -a 256 "$(basename "$archive")" >"$(basename "$archive").sha256")
echo "$archive"
