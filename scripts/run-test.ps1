# =====================================================================
# run-test.ps1 - Executor de testes JMeter para Windows
# =====================================================================
# Uso (PowerShell):
#   .\run-test.ps1 -TestType load
#   .\run-test.ps1 -TestType spike
#   .\run-test.ps1 -TestType load -Threads 500 -TargetRps 300
#
# Pre-requisitos:
#   - Apache JMeter 5.6.x instalado
#   - Variavel de ambiente JMETER_HOME OU 'jmeter.bat' no PATH
# =====================================================================

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("load", "spike")]
    [string]$TestType = "load",

    [int]$Threads = 0,
    [int]$TargetRps = 0,
    [int]$Duration = 0,
    [int]$RampUp = 0
)

$ErrorActionPreference = "Stop"

$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Definition
$ProjectRoot = Split-Path -Parent $ScriptDir

# Resolve binario do JMeter
$JMeterBin = $null
if (Get-Command "jmeter.bat" -ErrorAction SilentlyContinue) {
    $JMeterBin = "jmeter.bat"
} elseif ($env:JMETER_HOME -and (Test-Path "$env:JMETER_HOME\bin\jmeter.bat")) {
    $JMeterBin = "$env:JMETER_HOME\bin\jmeter.bat"
} else {
    Write-Error "JMeter nao encontrado. Defina JMETER_HOME ou adicione jmeter.bat ao PATH."
    exit 1
}

switch ($TestType) {
    "load"  {
        $Jmx       = "$ProjectRoot\test-plans\blazedemo-load-test.jmx"
        $ReportDir = "$ProjectRoot\reports\load-test"
    }
    "spike" {
        $Jmx       = "$ProjectRoot\test-plans\blazedemo-spike-test.jmx"
        $ReportDir = "$ProjectRoot\reports\spike-test"
    }
}

if (Test-Path $ReportDir) {
    Remove-Item -Recurse -Force $ReportDir
}
New-Item -ItemType Directory -Force -Path $ReportDir | Out-Null

Write-Host "==========================================================="
Write-Host " Executando teste: $TestType"
Write-Host " JMX:    $Jmx"
Write-Host " Output: $ReportDir"
Write-Host "==========================================================="

$Args = @(
    "-n",
    "-t", $Jmx,
    "-l", "$ReportDir\result.jtl",
    "-e", "-o", "$ReportDir\html-report",
    "-j", "$ReportDir\jmeter.log",
    "-q", "$ScriptDir\user.properties"
)

if ($Threads   -gt 0) { $Args += "-Jthreads=$Threads" }
if ($TargetRps -gt 0) { $Args += "-Jtarget.rps=$TargetRps" }
if ($Duration  -gt 0) { $Args += "-Jduration=$Duration" }
if ($RampUp    -gt 0) { $Args += "-Jrampup=$RampUp" }

& $JMeterBin $Args

if ($LASTEXITCODE -ne 0) {
    Write-Error "Execucao do JMeter falhou (exit code: $LASTEXITCODE)"
    exit $LASTEXITCODE
}

Write-Host "==========================================================="
Write-Host " Execucao concluida!"
Write-Host " Relatorio HTML: $ReportDir\html-report\index.html"
Write-Host "==========================================================="
