#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Godot = "godot",
    [switch]$SkipTests,
    [switch]$TestOnly,
    [string]$Output = ""
)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$engine = (Get-Command $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
if (-not $Output) { $Output = Join-Path (Split-Path $root -Parent) "Emberwatch-Windows" }
$Output = [IO.Path]::GetFullPath($Output)
if ($Output.StartsWith($root + "\", [StringComparison]::OrdinalIgnoreCase) -or $Output -eq $root) {
    throw "Choose an output directory outside the project."
}
New-Item -Path $Output -ItemType Directory -Force | Out-Null

function Invoke-EmberwatchEngine {
    param([string[]]$Parameters, [string]$Log)
    $logFile = Join-Path $Output $Log
    $processArgs = @("--headless","--path",$root,"--log-file",$logFile) + $Parameters
    & $engine @processArgs
    if ($LASTEXITCODE -ne 0) { throw "Godot exit code $LASTEXITCODE. Check $logFile" }
    if (-not (Test-Path -LiteralPath $logFile)) { throw "Use the Godot console executable." }
    if (Select-String -LiteralPath $logFile -Pattern '^(?:SCRIPT |SHADER )?ERROR:' -Quiet) {
        throw "Engine reported errors. Check $logFile"
    }
}

Invoke-EmberwatchEngine -Parameters @("--editor","--import") -Log "import.log"
if (-not $SkipTests) {
    foreach ($suite in "tests","wtests","ctests","ttests","rtests","ftests","htests","ntests","stests","btests","ltests","trtests","atests","dispatch","islands","villages","estuary","academy","lore","sun","journeys","paved") {
        Invoke-EmberwatchEngine -Parameters @("--fixed-fps","60","--quit-after","9000","--","--verify=$suite") -Log "$suite.log"
        $log = Join-Path $Output "$suite.log"
        if (-not (Select-String -LiteralPath $log -Pattern '^(?:(?:WORLD|CEDAR|TRADE|RIVER|CAMERA|SHELTER|NEIGHBOR|RELAY|BIKE|GUEST|SOUTH|AIRFIELD|RECOVERY|ISLAND|VILLAGE|ESTUARY|ACADEMY|LORE|SUN)_)?TESTS_COMPLETE [1-9][0-9]* failures 0$' -Quiet)) {
            throw "Test suite incomplete or failed. Check $log"
        }
    }
}
if (-not $TestOnly) {
    $exe = Join-Path $Output "余烬防线.exe"
    Invoke-EmberwatchEngine -Parameters @("--export-release","Windows",$exe) -Log "export.log"
    if (-not (Test-Path -LiteralPath $exe)) { throw "No exported executable found." }
    $versionLine = Select-String -LiteralPath (Join-Path $root "project.godot") -Pattern '^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$'
    if (-not $versionLine) { throw "Check the project version in project.godot." }
    $expected = $versionLine.Matches[0].Groups[1].Value + ".0"
    $metadata = (Get-Item -LiteralPath $exe).VersionInfo
    if ($metadata.FileVersion -ne $expected -or $metadata.ProductVersion -ne $expected) {
        throw "Windows version mismatch. Expected $expected in the exported executable."
    }
    foreach ($file in "玩法说明.txt","出行指南.md","设计参考.md","CREDITS.txt","GODOT-LICENSES.txt") {
        Copy-Item -LiteralPath (Join-Path $root $file) -Destination $Output -Force
    }
    $guideImages = Join-Path $Output "docs"
    New-Item -ItemType Directory -Path $guideImages -Force | Out-Null
    foreach ($image in "star-tide.png","sun-drive.png","sun-whale.png","sun-map.png") {
        Copy-Item -LiteralPath (Join-Path $root "docs\$image") -Destination $guideImages -Force
    }
    Copy-Item -LiteralPath (Join-Path $root "docs\日原骑行图册.html") -Destination $guideImages -Force
    $roadPhotos = Join-Path $guideImages "roadshots"
    New-Item -ItemType Directory -Path $roadPhotos -Force | Out-Null
    Get-ChildItem -LiteralPath (Join-Path $root "docs\roadshots") -File -Filter "*.jpg" | Copy-Item -Destination $roadPhotos -Force
    Write-Output "Windows x86_64 build ready at $exe"
}
