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
    foreach ($suite in "tests","wtests","ctests","ttests","rtests","ftests","htests","ntests","stests","btests","ltests","trtests","atests","dispatch","islands") {
        Invoke-EmberwatchEngine -Parameters @("--fixed-fps","60","--quit-after","9000","--","--verify=$suite") -Log "$suite.log"
        $log = Join-Path $Output "$suite.log"
        if (-not (Select-String -LiteralPath $log -Pattern '^(?:(?:WORLD|CEDAR|TRADE|RIVER|CAMERA|SHELTER|NEIGHBOR|RELAY|BIKE|GUEST|SOUTH|AIRFIELD|RECOVERY|ISLAND)_)?TESTS_COMPLETE [1-9][0-9]* failures 0$' -Quiet)) {
            throw "Test suite incomplete or failed. Check $log"
        }
    }
}
if (-not $TestOnly) {
    $exe = Join-Path $Output "余烬防线.exe"
    Invoke-EmberwatchEngine -Parameters @("--export-release","Windows",$exe) -Log "export.log"
    if (-not (Test-Path -LiteralPath $exe)) { throw "No exported executable found." }
    foreach ($file in "玩法说明.txt","CREDITS.txt","GODOT-LICENSES.txt") {
        Copy-Item -LiteralPath (Join-Path $root $file) -Destination $Output -Force
    }
    Write-Output "Windows x86_64 build ready at $exe"
}
