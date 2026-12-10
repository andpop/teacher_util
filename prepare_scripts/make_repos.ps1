#!pwsh
param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$namesFile,

    [Parameter(Mandatory=$true, Position=1)]
    [string]$teacherRepoBase
)

# Проверка существования файла с именами
if (-not (Test-Path $namesFile)) {
    Write-Host "ERROR: Names file not found: $namesFile" -ForegroundColor red
    Write-Host "Usage: pwsh ./make_repos.ps1 <names_file> <teacher_repo_base>" -ForegroundColor yellow
    exit 1
}

# Загрузка токена GitHub
$scriptDir = $PSScriptRoot
$tokenPath = Join-Path $PSScriptRoot "..\token.txt"
# Ищем токен в корне проекта
if (-not (Test-Path $tokenPath)) {
    $tokenPath = Join-Path $PSScriptRoot "..\..\token.txt"
}
if (-not (Test-Path $tokenPath)) {
    Write-Host "ERROR: Token file not found. Expected token.txt in project root." -ForegroundColor red
    exit 1
}

$token = Get-Content $tokenPath -Raw
$token = $token.Trim()

if (-not $token) {
    Write-Host "ERROR: Token is empty" -ForegroundColor red
    exit 1
}

# Извлекаем username/org из teacherRepoBase
# teacherRepoBase = "https://api.github.com/repos/andpop-mrsu" => "andpop-mrsu"
$githubUser = ($teacherRepoBase -replace '^.*/repos/','').TrimEnd('/')

# URL для проверки существования репозитория
$repoBaseUrl = "https://api.github.com/repos/$githubUser"

# URL для создания репозитория (создаёт от имени аутентицированного пользователя)
$createRepoUrl = "https://api.github.com/user/repos"

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Student Repository Creator (GitHub)" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""
Write-Host "Names file: $namesFile" -ForegroundColor yellow
Write-Host "Teacher repo base: $teacherRepoBase" -ForegroundColor yellow
Write-Host ""

# Чтение имен из файла
$names = Get-Content $namesFile
if ($names.Count -eq 0) {
    Write-Host "ERROR: Names file is empty: $namesFile" -ForegroundColor red
    exit 1
}

# Создание репозиториев
$createdCount = 0
$skippedCount = 0
$errorCount = 0

foreach ($name in $names) {
    $name = $name.Trim()

    # Пропускаем пустые строки и комментарии
    if ($name -eq "" -or $name.StartsWith('#')) {
        continue
    }

    Write-Host "Processing: $name" -ForegroundColor darkGray

    # Проверяем, существует ли репозиторий
    $repoUrl = "$repoBaseUrl/$name"
    $headers = @{
        "Authorization" = "Token $token"
        "Accept" = "application/vnd.github.v3+json"
    }

    try {
        $response = Invoke-RestMethod -Uri $repoUrl -Headers $headers -Method Get -ErrorAction Stop
        Write-Host "  [SKIP] $name (already exists)" -ForegroundColor darkYellow
        $skippedCount++
    }
    catch {
        $statusCode = $_.Exception.Response.StatusCode.value__

        if ($statusCode -eq 404) {
            # Репозиторий не существует — создаём
            $body = @{
                name = $name
                description = "Student lab repository"
                private = $false
            } | ConvertTo-Json

            try {
                Invoke-RestMethod -Uri $createRepoUrl -Headers $headers -Method Post -Body $body -ContentType "application/json" -ErrorAction Stop | Out-Null
                Write-Host "  [OK] Created: $name" -ForegroundColor green
                $createdCount++
            }
            catch {
                Write-Host "  [ERROR] Failed to create: $name" -ForegroundColor red
                Write-Host "    $($_.Exception.Message)" -ForegroundColor red
                $errorCount++
            }
        }
        else {
            Write-Host "  [ERROR] Failed to check: $name (HTTP $statusCode)" -ForegroundColor red
            Write-Host "    $($_.Exception.Message)" -ForegroundColor red
            $errorCount++
        }
    }
}

# Итоговая статистика
Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Summary" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Created:  $createdCount" -ForegroundColor green
if ($skippedCount -gt 0) {
    Write-Host " Skipped:  $skippedCount (already exists)" -ForegroundColor darkYellow
}
if ($errorCount -gt 0) {
    Write-Host " Errors:   $errorCount" -ForegroundColor red
}
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""
