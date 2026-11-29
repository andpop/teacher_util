#!pwsh
param(
    [string]$dirIndex = ""
)

# Загружаем конфигурацию
$configPath = Join-Path $PSScriptRoot "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$baseStudentDir = $config.baseStudentDir
$teacherRepo = $config.teacherRepo

$headers = @{}
$token = ''
if (Test-Path (Join-Path $PSScriptRoot "token.txt")) {
    $token = (Get-Content (Join-Path $PSScriptRoot "token.txt") -Raw).Trim()
}
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

# Запрашиваем выбор подкаталога
Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Student Labs Check - Pull Request Evaluation" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

$studentDirs = Get-ChildItem $baseStudentDir -Attributes Directory

if ($studentDirs.Count -eq 0) {
    Write-Host "No subdirectories found in $baseStudentDir" -ForegroundColor red
    exit 1
}

Write-Host "Available student directories:" -ForegroundColor yellow
for ($i = 0; $i -lt $studentDirs.Count; $i++) {
    Write-Host "  $($i + 1). $($studentDirs[$i].Name)" -ForegroundColor darkGray
}
Write-Host ""

$selectedIndex = $null

if ($dirIndex -ne "") {
    if ([int]::TryParse($dirIndex, [ref]$selectedIndex)) {
        $selectedIndex--
        if ($selectedIndex -lt 0 -or $selectedIndex -ge $studentDirs.Count) {
            Write-Host "Invalid directory index: $dirIndex" -ForegroundColor red
            exit 1
        }
    }
}

if ($null -eq $selectedIndex) {
    do {
        $prompt = "Select directory number (1-$($studentDirs.Count)) or 'q' to quit: "
        Write-Host $prompt -NoNewline -ForegroundColor cyan
        $input = [Console]::ReadLine()

        if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
            Write-Host "Cancelled." -ForegroundColor darkGray
            exit 0
        }

        if ([int]::TryParse($input, [ref]$selectedIndex)) {
            $selectedIndex--
            if ($selectedIndex -ge 0 -and $selectedIndex -lt $studentDirs.Count) {
                break
            }
        }
        Write-Host "Invalid selection. Please try again." -ForegroundColor red
    } while ($true)
}

$selectedDir = $studentDirs[$selectedIndex]
$studentDirsPath = $selectedDir.FullName

Write-Host ""
Write-Host "Selected: $studentDirsPath" -ForegroundColor green
Write-Host "========================================================" -ForegroundColor cyan

. ./pull_requests.ps1

$logPath = Join-Path $PSScriptRoot "log.txt"
if (Test-Path $logPath) { Remove-Item $logPath }
Start-Transcript -Path $logPath -UseMinimalHeader

$studentDirs = Get-ChildItem $studentDirsPath -Attributes Directory
$studentDirs | ForEach-Object { Check-Student -studentName $_.Name }

Stop-Transcript

Write-Host ""
Write-Host "Transcript saved to: $logPath" -ForegroundColor darkGray
Write-Host "========================================================" -ForegroundColor cyan
