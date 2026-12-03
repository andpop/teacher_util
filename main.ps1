#!pwsh

# Загружаем конфигурацию
$configPath = Join-Path $PSScriptRoot "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$baseStudentDir = $config.baseStudentDir

function Show-Menu {
    Write-Host ""
    Write-Host "========================================================" -ForegroundColor cyan
    Write-Host "           Teacher Utility - Main Menu" -ForegroundColor cyan
    Write-Host "========================================================" -ForegroundColor cyan
    Write-Host ""
    Write-Host "Available actions:" -ForegroundColor yellow
    Write-Host "  1. Check assignments" -ForegroundColor darkGray
    Write-Host "  2. View PR statistics" -ForegroundColor darkGray
    Write-Host "  3. View task statistics" -ForegroundColor darkGray
    Write-Host "  4. Quit" -ForegroundColor darkGray
    Write-Host ""
}

# Основной цикл меню
do {
    Show-Menu

    do {
        $prompt = "Select action number (1-4) or 'q' to quit: "
        Write-Host $prompt -NoNewline -ForegroundColor cyan
        $input = [Console]::ReadLine()

        if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
            Write-Host ""
            Write-Host "Goodbye!" -ForegroundColor darkGray
            exit 0
        }

        $actionChoice = $null
        if ([int]::TryParse($input, [ref]$actionChoice)) {
            if ($actionChoice -ge 1 -and $actionChoice -le 4) {
                break
            }
        }
        Write-Host "Invalid selection. Please try again." -ForegroundColor red
    } while ($true)

    if ($actionChoice -eq 4) {
        Write-Host ""
        Write-Host "Goodbye!" -ForegroundColor darkGray
        exit 0
    }

    $scriptMap = @{
        1 = @{ script = "./scripts/check_prs.ps1";  label = "Check assignments" }
        2 = @{ script = "./scripts/pr_stat.ps1";    label = "View PR statistics" }
        3 = @{ script = "./scripts/repo_stat.ps1";  label = "View task statistics" }
    }
    $current = $scriptMap[$actionChoice]
    $scriptName = $current.script
    $label = $current.label

    Write-Host ""
    Write-Host "Selected: $label" -ForegroundColor green

    # --- Выбор каталога ---
    $studentDirs = Get-ChildItem $baseStudentDir -Attributes Directory

    if ($studentDirs.Count -eq 0) {
        Write-Host "No subdirectories found in $baseStudentDir" -ForegroundColor red
        continue
    }

    Write-Host ""
    Write-Host "Available student directories:" -ForegroundColor yellow
    for ($i = 0; $i -lt $studentDirs.Count; $i++) {
        Write-Host "  $($i + 1). $($studentDirs[$i].Name)" -ForegroundColor darkGray
    }
    Write-Host ""

    $selectedIndex = $null
    do {
        $prompt = "Select directory number (1-$($studentDirs.Count)) or 'q' to quit: "
        Write-Host $prompt -NoNewline -ForegroundColor cyan
        $input = [Console]::ReadLine()

        if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
            $selectedIndex = -1
            break
        }

        if ([int]::TryParse($input, [ref]$selectedIndex)) {
            if ($selectedIndex -ge 1 -and $selectedIndex -le $studentDirs.Count) {
                $selectedIndex--
                break
            } else {
                $selectedIndex = $null
            }
        }
        Write-Host "Invalid selection. Please try again." -ForegroundColor red
    } while ($null -ne $selectedIndex)

    if ($selectedIndex -eq -1) {
        continue
    }

    $studentDirsPath = $studentDirs[$selectedIndex].FullName

    Write-Host ""
    Write-Host "Selected: $studentDirsPath" -ForegroundColor green
    Write-Host "========================================================" -ForegroundColor cyan

    # --- Запуск дочернего скрипта ---
    Write-Host ""
    Write-Host "Running $label..." -ForegroundColor yellow
    Write-Host ""

    & $scriptName -studentDirsPath $studentDirsPath

    Write-Host ""
    Write-Host "========================================================" -ForegroundColor cyan
    Write-Host "Done." -ForegroundColor cyan
    Write-Host ""

} while ($true)
