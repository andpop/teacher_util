#!pwsh
param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$namesFile,

    [Parameter(Mandatory=$true, Position=1)]
    [string]$baseDir
)

# Проверка существования файла с именами
if (-not (Test-Path $namesFile)) {
    Write-Host "ERROR: Names file not found: $namesFile" -ForegroundColor red
    Write-Host "Usage: pwsh ./make_folders.ps1 <names_file> <base_directory>" -ForegroundColor yellow
    exit 1
}

# Проверка существования базового каталога
if (-not (Test-Path $baseDir)) {
    Write-Host "ERROR: Base directory not found: $baseDir" -ForegroundColor red
    Write-Host "Usage: pwsh ./make_folders.ps1 <names_file> <base_directory>" -ForegroundColor yellow
    exit 1
}

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Student Directory Creator" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""
Write-Host "Names file: $namesFile" -ForegroundColor yellow
Write-Host "Base directory: $baseDir" -ForegroundColor yellow
Write-Host ""

# Чтение имен из файла
$names = Get-Content $namesFile
if ($names.Count -eq 0) {
    Write-Host "ERROR: Names file is empty: $namesFile" -ForegroundColor red
    exit 1
}

# Создание каталогов
$createdCount = 0
$skippedCount = 0
$errorCount = 0

foreach ($name in $names) {
    $name = $name.Trim()

    # Пропускаем пустые строки и комментарии
    if ($name -eq "" -or $name.StartsWith('#')) {
        continue
    }

    $fullPath = Join-Path $baseDir $name

    if (Test-Path $fullPath) {
        Write-Host "  [SKIP] $name (already exists)" -ForegroundColor darkYellow
        $skippedCount++
        continue
    }

    try {
        New-Item -ItemType Directory -Path $fullPath | Out-Null
        Write-Host "  [OK] Created: $name" -ForegroundColor green
        $createdCount++
    }
    catch {
        Write-Host "  [ERROR] Failed to create: $name" -ForegroundColor red
        Write-Host "    $($_.Exception.Message)" -ForegroundColor red
        $errorCount++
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
