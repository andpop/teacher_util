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
$configPath = Join-Path $PSScriptRoot "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$teacherRepo = $config.teacherRepo

$headers = @{}
$token = ''
if (Test-Path (Join-Path $PSScriptRoot "token.txt")) {
    $token = (Get-Content (Join-Path $PSScriptRoot "token.txt") -Raw).Trim()
}
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

if (-not (Test-Path (Join-Path $PSScriptRoot "token.txt"))) {
    Write-Host "ERROR: token.txt not found. Please create a GitHub API token file." -ForegroundColor red
    exit 1
}

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Student Labs Check - Pull Request Evaluation" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

. ./pull_requests.ps1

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
