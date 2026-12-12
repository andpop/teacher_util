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
    Write-Host "  3. Create student repositories" -ForegroundColor darkGray
    Write-Host "  4. Link local repositories to GitHub" -ForegroundColor darkGray
    Write-Host "  5. Quit" -ForegroundColor darkGray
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
            if ($actionChoice -ge 1 -and $actionChoice -le 5) {
                break
            }
        }
        Write-Host "Invalid selection. Please try again." -ForegroundColor red
    } while ($true)

    if ($actionChoice -eq 5) {
        Write-Host ""
        Write-Host "Goodbye!" -ForegroundColor darkGray
        exit 0
    }

    $scriptMap = @{
        1 = @{ script = "./prepare_scripts/prepare_names.ps1"; label = "Prepare names file" }
        2 = @{ script = "./prepare_scripts/make_folders.ps1";  label = "Create student directories (from file)" }
        3 = @{ script = "./prepare_scripts/make_repos.ps1";   label = "Create student repositories (from file)" }
        4 = @{ script = "./prepare_scripts/link_repos.ps1";  label = "Link local repositories to GitHub" }
    }
    $current = $scriptMap[$actionChoice]
    $scriptName = $current.script
    $label = $current.label

    Write-Host ""
    Write-Host "Selected: $label" -ForegroundColor green

    # Специфичные запросы для каждого действия
    if ($actionChoice -eq 2) {
        # Ищем файлы *_names.txt в папке prepare_scripts
        $namesDir = Join-Path $PSScriptRoot "prepare_scripts"
        $namesFiles = Get-ChildItem -Path $namesDir -Filter "*_names.txt"

        if ($namesFiles.Count -eq 0) {
            Write-Host ""
            Write-Host "ERROR: No names files ( *_names.txt ) found in $namesDir" -ForegroundColor red
            Write-Host "Run 'Prepare names file' first." -ForegroundColor yellow
            continue
        }

        Write-Host ""
        Write-Host "Available names files:" -ForegroundColor yellow
        for ($i = 0; $i -lt $namesFiles.Count; $i++) {
            Write-Host "  $($i + 1). $($namesFiles[$i].Name)" -ForegroundColor darkGray
        }
        Write-Host ""

        $selectedIndex = $null
        do {
            $prompt = "Select names file number (1-$($namesFiles.Count)) or 'q' to quit: "
            Write-Host $prompt -NoNewline -ForegroundColor cyan
            $input = [Console]::ReadLine()

            if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
                $selectedIndex = -1
                break
            }

            if ([int]::TryParse($input, [ref]$selectedIndex)) {
                if ($selectedIndex -ge 1 -and $selectedIndex -le $namesFiles.Count) {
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

        $namesFile = $namesFiles[$selectedIndex].FullName

        Write-Host "Selected: $($namesFiles[$selectedIndex].Name)" -ForegroundColor green

        # Показать список существующих подкаталогов
        Write-Host ""
        $subdirs = Get-ChildItem -Path $baseStudentDir -Attributes Directory
        if ($subdirs.Count -gt 0) {
            Write-Host "Existing subdirectories in ${baseStudentDir}:" -ForegroundColor yellow
            foreach ($dir in $subdirs) {
                Write-Host "  - $($dir.Name)" -ForegroundColor darkGray
            }
        }
        else {
            Write-Host "No existing subdirectories in $baseStudentDir" -ForegroundColor darkGray
        }

        # Запрос каталога для изучаемой дисциплины
        Write-Host ""
        Write-Host -NoNewline "Enter discipline directory name (e.g. DBTech): " -ForegroundColor cyan
        $disciplineDir = [Console]::ReadLine()

        if (-not $disciplineDir -or $disciplineDir.Trim() -eq "") {
            Write-Host "Discipline directory cannot be empty." -ForegroundColor red
            continue
        }
        $disciplineDir = $disciplineDir.Trim()

        # Формируем полный путь: baseStudentDir + disciplineDir
        $fullBaseDir = Join-Path $baseStudentDir $disciplineDir

        # Создаём каталог, если он не существует
        if (-not (Test-Path $fullBaseDir)) {
            try {
                New-Item -ItemType Directory -Path $fullBaseDir -Force | Out-Null
                Write-Host "Created directory: $fullBaseDir" -ForegroundColor green
            }
            catch {
                Write-Host "ERROR: Failed to create directory: $fullBaseDir" -ForegroundColor red
                Write-Host "  $($_.Exception.Message)" -ForegroundColor red
                continue
            }
        }
        else {
            Write-Host "Directory already exists: $fullBaseDir" -ForegroundColor darkYellow
        }

        Write-Host "Using base directory: $fullBaseDir" -ForegroundColor cyan

        Write-Host ""
        Write-Host "Running $label..." -ForegroundColor yellow
        Write-Host ""

        & $scriptName -namesFile $namesFile -baseDir $fullBaseDir
    }
    elseif ($actionChoice -eq 3) {
        # Ищем файлы *_names.txt в папке prepare_scripts
        $namesDir = Join-Path $PSScriptRoot "prepare_scripts"
        $namesFiles = Get-ChildItem -Path $namesDir -Filter "*_names.txt"

        if ($namesFiles.Count -eq 0) {
            Write-Host ""
            Write-Host "ERROR: No names files ( *_names.txt ) found in $namesDir" -ForegroundColor red
            Write-Host "Run 'Prepare names file' first." -ForegroundColor yellow
            continue
        }

        Write-Host ""
        Write-Host "Available names files:" -ForegroundColor yellow
        for ($i = 0; $i -lt $namesFiles.Count; $i++) {
            Write-Host "  $($i + 1). $($namesFiles[$i].Name)" -ForegroundColor darkGray
        }
        Write-Host ""

        $selectedIndex = $null
        do {
            $prompt = "Select names file number (1-$($namesFiles.Count)) or 'q' to quit: "
            Write-Host $prompt -NoNewline -ForegroundColor cyan
            $input = [Console]::ReadLine()

            if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
                $selectedIndex = -1
                break
            }

            if ([int]::TryParse($input, [ref]$selectedIndex)) {
                if ($selectedIndex -ge 1 -and $selectedIndex -le $namesFiles.Count) {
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

        $namesFile = $namesFiles[$selectedIndex].FullName
        Write-Host "Selected: $($namesFiles[$selectedIndex].Name)" -ForegroundColor green

        # Используем teacherRepo из config.json
        $teacherRepo = $config.teacherRepo

        Write-Host "Using teacher repo: $teacherRepo" -ForegroundColor cyan
        Write-Host ""
        Write-Host "Running $label..." -ForegroundColor yellow
        Write-Host ""

        & $scriptName -namesFile $namesFile -teacherRepoBase $teacherRepo
    }
    elseif ($actionChoice -eq 4) {
        # Link local repositories — читает config.json внутри скрипта
        # Запрашивает имя подкаталога с репозиториями
        Write-Host ""
        Write-Host "Running $label..." -ForegroundColor yellow
        Write-Host ""

        & $scriptName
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
