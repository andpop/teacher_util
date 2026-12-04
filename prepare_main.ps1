#!pwsh

# Загружаем конфигурацию
$configPath = Join-Path $PSScriptRoot "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "ERROR: Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$baseStudentDir = $config.baseStudentDir

function Show-Menu {
    Write-Host ""
    Write-Host "========================================================" -ForegroundColor cyan
    Write-Host "           Prepare Infrastructure - Main Menu" -ForegroundColor cyan
    Write-Host "========================================================" -ForegroundColor cyan
    Write-Host ""
    Write-Host "Available actions:" -ForegroundColor yellow
    Write-Host "  1. Prepare names file" -ForegroundColor darkGray
    Write-Host "  2. Create student directories" -ForegroundColor darkGray
    Write-Host "  3. Quit" -ForegroundColor darkGray
    Write-Host ""
}

# Основной цикл меню
do {
    Show-Menu

    do {
        $prompt = "Select action number (1-3) or 'q' to quit: "
        Write-Host $prompt -NoNewline -ForegroundColor cyan
        $input = [Console]::ReadLine()

        if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
            Write-Host ""
            Write-Host "Goodbye!" -ForegroundColor darkGray
            exit 0
        }

        $actionChoice = $null
        if ([int]::TryParse($input, [ref]$actionChoice)) {
            if ($actionChoice -ge 1 -and $actionChoice -le 3) {
                break
            }
        }
        Write-Host "Invalid selection. Please try again." -ForegroundColor red
    } while ($true)

    if ($actionChoice -eq 3) {
        Write-Host ""
        Write-Host "Goodbye!" -ForegroundColor darkGray
        exit 0
    }

    $scriptMap = @{
        1 = @{ script = "./prepare_scripts/prepare_names.ps1"; label = "Prepare names file" }
        2 = @{ script = "./prepare_scripts/make_folders.ps1";  label = "Create student directories" }
    }
    $current = $scriptMap[$actionChoice]
    $scriptName = $current.script
    $label = $current.label

    Write-Host ""
    Write-Host "Selected: $label" -ForegroundColor green

    # Специфичные запросы для каждого действия
    if ($actionChoice -eq 2) {
        Write-Host ""
        Write-Host -NoNewline "Enter names file path (e.g. 304_DB_names.txt): " -ForegroundColor cyan
        $namesFile = [Console]::ReadLine()

        if (-not $namesFile -or $namesFile.Trim() -eq "") {
            Write-Host "Names file cannot be empty." -ForegroundColor red
            continue
        }
        $namesFile = $namesFile.Trim()

        # Проверяем существование файла
        if (-not (Test-Path $namesFile)) {
            Write-Host "ERROR: Names file not found: $namesFile" -ForegroundColor red
            continue
        }

        # Базовый каталог берём из config.json
        Write-Host "Using base directory from config.json: $baseStudentDir" -ForegroundColor cyan

        # Проверяем существование каталога
        if (-not (Test-Path $baseStudentDir)) {
            Write-Host "ERROR: Base directory not found: $baseStudentDir" -ForegroundColor red
            continue
        }

        Write-Host ""
        Write-Host "Running $label..." -ForegroundColor yellow
        Write-Host ""

        & $scriptName -namesFile $namesFile -baseDir $baseStudentDir
    }
    else {
        Write-Host ""
        Write-Host "Running $label..." -ForegroundColor yellow
        Write-Host ""

        & $scriptName
    }

    Write-Host ""
    Write-Host "========================================================" -ForegroundColor cyan
    Write-Host "Done." -ForegroundColor cyan
    Write-Host ""

} while ($true)
