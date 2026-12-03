#!pwsh
param(
    [string]$studentDirsPath = ""
)

if (-not $studentDirsPath) {
    Write-Host "Usage: pwsh ./check_prs.ps1 -studentDirsPath </path/to/student/dirs>" -ForegroundColor red
    exit 1
}

if (-not (Test-Path $studentDirsPath)) {
    Write-Host "Directory not found: $studentDirsPath" -ForegroundColor red
    exit 1
}

# Загружаем конфигурацию
$configPath = Join-Path (Split-Path $PSScriptRoot -Parent) "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$teacherRepo = $config.teacherRepo

$headers = @{}
$rootDir = Split-Path $PSScriptRoot -Parent
$tokenPath = Join-Path $rootDir "token.txt"
$token = ''
if (Test-Path $tokenPath) {
    $token = (Get-Content $tokenPath -Raw).Trim()
}
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

if (-not (Test-Path $tokenPath)) {
    Write-Host "ERROR: token.txt not found. Please create a GitHub API token file." -ForegroundColor red
    exit 1
}

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Student Labs Check - Pull Request Evaluation" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

. "$PSScriptRoot/pull_requests.ps1"

$checksDir = Join-Path $studentDirsPath "Checks"
if (-not (Test-Path $checksDir)) {
    Write-Host ""
    Write-Host "ERROR: Checks directory not found: $checksDir" -ForegroundColor red
    exit 1
}

$script:CheckAborted = $false
$students = Get-ChildItem $studentDirsPath -Attributes Directory | Where-Object { $_.Name -ne "Checks" }
foreach ($student in $students) {
    if ($script:CheckAborted) { break }
    Check-Student -studentName $student.Name
}

if ($script:CheckAborted) {
    Write-Host ""
    Write-Host "Check stopped early." -ForegroundColor yellow
}

Write-Host "========================================================" -ForegroundColor cyan
