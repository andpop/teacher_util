#!pwsh

# Загружаем конфигурацию
$configPath = Join-Path $PSScriptRoot "..\config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "ERROR: Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$baseStudentDir = $config.baseStudentDir
$teacherGitProfile = $config.teacher_git_profile
$teacherEmail = $config.teacher_email

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Link Local Repositories to GitHub" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""
Write-Host "Base directory: $baseStudentDir" -ForegroundColor yellow
Write-Host "Teacher profile: $teacherGitProfile" -ForegroundColor yellow
Write-Host "Teacher email: $teacherEmail" -ForegroundColor yellow
Write-Host ""

# Получаем список подкаталогов
$subdirs = Get-ChildItem -Path $baseStudentDir -Attributes Directory
if ($subdirs.Count -eq 0) {
    Write-Host "No subdirectories found in $baseStudentDir" -ForegroundColor darkYellow
    exit 0
}

Write-Host "Available subdirectories:" -ForegroundColor yellow
for ($i = 0; $i -lt $subdirs.Count; $i++) {
    Write-Host "  $($i + 1). $($subdirs[$i].Name)" -ForegroundColor darkGray
}
Write-Host ""

# Выбор каталога
$selectedIndex = $null
do {
    $prompt = "Select directory number (1-$($subdirs.Count)) or 'q' to quit: "
    Write-Host $prompt -NoNewline -ForegroundColor cyan
    $input = [Console]::ReadLine()

    if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
        $selectedIndex = -1
        break
    }

    if ([int]::TryParse($input, [ref]$selectedIndex)) {
        if ($selectedIndex -ge 1 -and $selectedIndex -le $subdirs.Count) {
            break
        } else {
            $selectedIndex = $null
        }
    }
    Write-Host "Invalid selection. Please try again." -ForegroundColor red
} while ($true)

if ($selectedIndex -eq -1) {
    exit 0
}

$reposDir = $subdirs[$selectedIndex - 1].Name
$fullReposDir = Join-Path $baseStudentDir $reposDir

Write-Host "Selected: $reposDir" -ForegroundColor green
Write-Host ""

# Получаем список подкаталогов студентов
$studentDirs = Get-ChildItem -Path $fullReposDir -Attributes Directory
if ($studentDirs.Count -eq 0) {
    Write-Host "No student subdirectories found in $fullReposDir" -ForegroundColor darkYellow
    exit 0
}

$linkedCount = 0
$errorCount = 0
$warningsCount = 0

foreach ($dir in $studentDirs) {
    $repoName = $dir.Name
    $studentPath = $dir.FullName

    Write-Host "Processing: $repoName" -ForegroundColor darkGray

    try {
        # Переходим в каталог студента
        Set-Location $studentPath

        # Инициализируем git-репозиторий (если ещё не инициализирован)
        if (-not (Test-Path ".git")) {
            & git init | Out-Null
            if ($?) {
                Write-Host "  [OK] Initialized git repo" -ForegroundColor green
            }
            else {
                Write-Host "  [ERROR] Failed to initialize git repo" -ForegroundColor red
                $errorCount++
                Set-Location -Path $PSScriptRoot
                continue
            }
        }

        # Настраиваем email
        & git config user.email $teacherEmail | Out-Null

        # Проверяем, есть ли уже remote "teacher"
        $existingRemote = (& git remote | Out-String).Trim().Split("`n") -eq "teacher"
        if ($existingRemote) {
            # Обновляем URL существующего remote
            & git remote set-url teacher "${teacherGitProfile}/${repoName}.git" | Out-Null
            Write-Host "  [OK] Updated remote 'teacher' URL" -ForegroundColor green
        }
        else {
            # Добавляем новый remote
            & git remote add teacher "${teacherGitProfile}/${repoName}.git" | Out-Null
            if ($?) {
                Write-Host "  [OK] Added remote 'teacher'" -ForegroundColor green
            }
            else {
                Write-Host "  [ERROR] Failed to add remote 'teacher'" -ForegroundColor red
                $errorCount++
                Set-Location -Path $PSScriptRoot
                continue
            }
        }

        # Загружаем информацию о репозитории через GitHub API
        $githubUser = ($config.teacherRepo -replace '^.*/repos/','').TrimEnd('/')
        $apiUrl = "https://api.github.com/repos/$githubUser/$repoName"
        $tokenPath = Join-Path $PSScriptRoot "..\token.txt"
        
        if (Test-Path $tokenPath) {
            $token = (Get-Content $tokenPath -Raw).Trim()
            $headers = @{
                "Authorization" = "Token $token"
                "Accept" = "application/vnd.github.v3+json"
            }

            try {
                $repoInfo = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Get -ErrorAction Stop

                # Fetch из remote teacher
                & git fetch teacher | Out-Null
                if ($?) {
                    # Создаём ветку master из teacher/master
                    & git checkout -B master teacher/master | Out-Null
                    Write-Host "  [OK] Linked and checked out master" -ForegroundColor green
                    $linkedCount++
                }
                else {
                    Write-Host "  [WARN] Remote added but fetch failed (repo may not exist)" -ForegroundColor darkYellow
                    $warningsCount++
                }
            }
            catch {
                $statusCode = $_.Exception.Response.StatusCode.value__
                if ($statusCode -eq 404) {
                    Write-Host "  [WARN] Repository '$repoName' not found on GitHub (HTTP 404)" -ForegroundColor darkYellow
                    $warningsCount++
                }
                else {
                    Write-Host "  [WARN] Remote added but fetch failed" -ForegroundColor darkYellow
                    $warningsCount++
                }
            }
        }
        else {
            # Токен не найден — просто добавляем remote без fetch
            Write-Host "  [WARN] Token not found, remote added but skip fetch" -ForegroundColor darkYellow
            $warningsCount++
        }
    }
    catch {
        Write-Host "  [ERROR] Unexpected error for $repoName" -ForegroundColor red
        Write-Host "    $($_.Exception.Message)" -ForegroundColor red
        $errorCount++
    }

    # Возвращаемся в исходный каталог
    Set-Location -Path $PSScriptRoot
}

# Итоговая статистика
Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Summary" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Linked:     $linkedCount" -ForegroundColor green
if ($warningsCount -gt 0) {
    Write-Host " Warnings:   $warningsCount" -ForegroundColor darkYellow
}
if ($errorCount -gt 0) {
    Write-Host " Errors:     $errorCount" -ForegroundColor red
}
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""
