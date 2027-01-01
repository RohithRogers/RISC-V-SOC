param(
    [ValidateSet('single_cycle', 'pipelined')]
    [string]$Core = 'single_cycle',

    [string]$Testbench = 'testbench'
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command iverilog -ErrorAction SilentlyContinue)) {
    throw 'Icarus Verilog (iverilog and vvp) must be available on PATH.'
}
if (-not (Get-Command vvp -ErrorAction SilentlyContinue)) {
    throw 'Icarus Verilog (iverilog and vvp) must be available on PATH.'
}

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$corePath = Join-Path $workspaceRoot $Core
$rtlPath = Join-Path $corePath 'rtl'
$tbPath = Join-Path $corePath 'tb'
$buildPath = Join-Path $corePath 'build'
$outputPath = Join-Path $buildPath ($Testbench + '.vvp')

if (-not (Test-Path -LiteralPath $corePath -PathType Container)) {
    throw "Core directory not found: $corePath"
}
if (-not (Test-Path -LiteralPath $rtlPath -PathType Container)) {
    throw "RTL directory not found: $rtlPath"
}
if (-not (Test-Path -LiteralPath $tbPath -PathType Container)) {
    throw "Testbench directory not found: $tbPath"
}

$rtlFiles = @(Get-ChildItem -LiteralPath $rtlPath -Filter '*.sv' -File | Sort-Object Name | ForEach-Object { $_.FullName })
$tbFiles = @(Get-ChildItem -LiteralPath $tbPath -Filter '*.sv' -File | Sort-Object Name | ForEach-Object { $_.FullName })
if ($rtlFiles.Count -eq 0) {
    throw "No SystemVerilog RTL files found in $rtlPath"
}
if ($tbFiles.Count -eq 0) {
    throw "No SystemVerilog testbench files found in $tbPath"
}

New-Item -ItemType Directory -Force -Path $buildPath | Out-Null
Push-Location $corePath
try {
    & iverilog -g2012 -s $Testbench -o $outputPath @tbFiles @rtlFiles
    if ($LASTEXITCODE -ne 0) {
        throw "iverilog failed with exit code $LASTEXITCODE."
    }

    & vvp $outputPath
    if ($LASTEXITCODE -ne 0) {
        throw "Simulation failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}
