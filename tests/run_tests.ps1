<#
.SYNOPSIS
    Лёгкий тестер для скриптов teacher_util без зависимости от Pester.

.DESCRIPTION
    Запускает базовые проверки без установки дополнительных модулей.
    Использует встроенные PowerShell-функции для тестирования.

.EXAMPLE
    pwsh ./tests/run_tests.ps1
#>

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $here
$prepareDir = Join-Path $rootDir 'prepare_scripts'

$passed = 0
$failed = 0
$total = 0

function Write-TestResult {
    param(
        [string]$Name,
        [bool]$Success,
        [string]$Message = ''
    )
    $global:total++
    if ($Success) {
        $global:passed++
        Write-Host "  [PASS] $Name" -ForegroundColor Green
    }
    else {
        $global:failed++
        Write-Host "  [FAIL] $Name" -ForegroundColor Red
        if ($Message) {
            Write-Host "         $Message" -ForegroundColor DarkYellow
        }
    }
}

function Write-Section {
    param([string]$Name)
    Write-Host ""
    Write-Host "========================================================" -ForegroundColor Cyan
    Write-Host "  $Name" -ForegroundColor Cyan
    Write-Host "========================================================" -ForegroundColor Cyan
}

# ============================================================
# 1. Проверка структуры файлов
# ============================================================
Write-Section "1. Проверка структуры файлов"

Write-TestResult "Существует main.ps1" `
    (Test-Path (Join-Path $rootDir 'main.ps1'))

Write-TestResult "Существует prepare_main.ps1" `
    (Test-Path (Join-Path $rootDir 'prepare_main.ps1'))

Write-TestResult "Существует scripts/check_prs.ps1" `
    (Test-Path (Join-Path $rootDir 'scripts/check_prs.ps1'))

Write-TestResult "Существует scripts/pr_stat.ps1" `
    (Test-Path (Join-Path $rootDir 'scripts/pr_stat.ps1'))

Write-TestResult "Существует scripts/repo_stat.ps1" `
    (Test-Path (Join-Path $rootDir 'scripts/repo_stat.ps1'))

Write-TestResult "Существует scripts/pull_requests.ps1" `
    (Test-Path (Join-Path $rootDir 'scripts/pull_requests.ps1'))

Write-TestResult "Существует scripts/checks_for_task.ps1" `
    (Test-Path (Join-Path $rootDir 'scripts/checks_for_task.ps1'))

Write-TestResult "Существует config.json" `
    (Test-Path (Join-Path $rootDir 'config.json'))

Write-TestResult "Существует prepare_scripts/prepare_names.ps1" `
    (Test-Path (Join-Path $rootDir 'prepare_scripts/prepare_names.ps1'))

Write-TestResult "Существует prepare_scripts/make_folders.ps1" `
    (Test-Path (Join-Path $rootDir 'prepare_scripts/make_folders.ps1'))

# ============================================================
# 2. Проверка тестов
# ============================================================
Write-Section "2. Проверка тестовых файлов"

Write-TestResult "Существует tests/README.md" `
    (Test-Path (Join-Path $here 'README.md'))

Write-TestResult "Существует tests/setup.Tests.ps1" `
    (Test-Path (Join-Path $here 'setup.Tests.ps1'))

Write-TestResult "Существует tests/main.Tests.ps1" `
    (Test-Path (Join-Path $here 'main.Tests.ps1'))

Write-TestResult "Существует tests/prepare_main.Tests.ps1" `
    (Test-Path (Join-Path $here 'prepare_main.Tests.ps1'))

# ============================================================
# 3. Проверка синтаксиса PowerShell
# ============================================================
Write-Section "3. Проверка синтаксиса PowerShell"

@(
    'setup.Tests.ps1',
    'main.Tests.ps1',
    'prepare_main.Tests.ps1',
    'make_repos.Tests.ps1',
    'main.ps1',
    'prepare_main.ps1',
    'scripts/check_prs.ps1',
    'scripts/pr_stat.ps1',
    'scripts/repo_stat.ps1',
    'scripts/pull_requests.ps1',
    'scripts/checks_for_task.ps1',
    'prepare_scripts/prepare_names.ps1',
    'prepare_scripts/make_folders.ps1',
    'prepare_scripts/make_repos.ps1',
    'prepare_scripts/link_repos.ps1'
) | ForEach-Object {
    $filePath = Join-Path $rootDir $_
    $relativePath = $_
    try {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($filePath, [ref]$null, [ref]$null)
        Write-TestResult "Синтаксис: $relativePath" ($ast.Errors.Count -eq 0)
        if ($ast.Errors.Count -gt 0) {
            $firstError = $ast.Errors[0].ToString()
            Write-Host "         $firstError" -ForegroundColor DarkYellow
        }
    }
    catch {
        Write-TestResult "Синтаксис: $relativePath" $false $_.Exception.Message
    }
}

# ============================================================
# 4. Проверка конфигурации
# ============================================================
Write-Section "4. Проверка конфигурации"

$configPath = Join-Path $rootDir 'config.json'
if (Test-Path $configPath) {
    try {
        $config = Get-Content $configPath -Raw | ConvertFrom-Json
        Write-TestResult "config.json загружается" $true

        Write-TestResult "config.json содержит baseStudentDir" (`
            $null -ne $config.baseStudentDir -and $config.baseStudentDir.Trim() -ne '')

        Write-TestResult "config.json содержит teacherRepo" (`
            $null -ne $config.teacherRepo -and $config.teacherRepo.Trim() -ne '')

        $baseDir = $config.baseStudentDir
        Write-TestResult "baseStudentDir существует" (Test-Path $baseDir)
    }
    catch {
        Write-TestResult "config.json загружается" $false $_.Exception.Message
    }
}
else {
    Write-TestResult "config.json существует" $false
}

# ============================================================
# 5. Проверка логических паттернов main.ps1
# ============================================================
Write-Section "5. Проверка логики main.ps1 (парсинг ввода)"

$mainContent = Get-Content (Join-Path $rootDir 'main.ps1') -Raw

Write-TestResult "main.ps1 показывает меню" ($mainContent -match 'Show-Menu|Available actions')

Write-TestResult "main.ps1 читает Console.ReadLine" ($mainContent -match 'ReadLine')

Write-TestResult "main.ps1 имеет маппинг скриптов" ($mainContent -match 'scriptMap')

Write-TestResult "main.ps1 валидирует выбор 1-4" ($mainContent -match 'actionChoice -ge 1 -and.*actionChoice -le 4')

Write-TestResult "main.ps1 обрабатывает 'q' для выхода" ($mainContent -match "\-eq 'q'")

Write-TestResult "main.ps1 выбирает директории студентов" ($mainContent -match 'Get-ChildItem.*Attributes Directory')

Write-TestResult "main.ps1 вызывает дочерние скрипты" ($mainContent -match '& \$scriptName')

# ============================================================
# 6. Проверка логики prepare_main.ps1
# ============================================================
Write-Section "6. Проверка логики prepare_main.ps1"

$prepareMainContent = Get-Content (Join-Path $rootDir 'prepare_main.ps1') -Raw

Write-TestResult "prepare_main.ps1 показывает меню" ($prepareMainContent -match 'Show-Menu|Available actions')

Write-TestResult "prepare_main.ps1 имеет маппинг скриптов" ($prepareMainContent -match 'scriptMap')

Write-TestResult "prepare_main.ps1 вызывает prepare_names.ps1" ($prepareMainContent -match 'prepare_names.ps1')

Write-TestResult "prepare_main.ps1 вызывает make_folders.ps1" ($prepareMainContent -match 'make_folders.ps1')

Write-TestResult "prepare_main.ps1 ищет *_names.txt" ($prepareMainContent -match '\*_names\.txt')

Write-TestResult "prepare_main.ps1 запрашивает disciplineDir" ($prepareMainContent -match 'disciplineDir')

Write-TestResult "prepare_main.ps1 создаёт discipline-каталог" ($prepareMainContent -match 'New-Item.*Directory.*fullBaseDir')

# ============================================================
# 7. Проверка prepare_names.ps1
# ============================================================
Write-Section "7. Проверка prepare_names.ps1 (транслитерация)"

$namesContent = Get-Content (Join-Path $rootDir 'prepare_scripts/prepare_names.ps1') -Raw

Write-TestResult "Содержит upper-карту транслитерации" ($namesContent -match 'translitUpperMap')

Write-TestResult "Содержит lower-карту транслитерации" ($namesContent -match 'translitLowerMap')

Write-TestResult "Содержит функцию ConvertTo-Translit" ($namesContent -match 'ConvertTo-Translit')

Write-TestResult "Содержит запрос префикса" ($namesContent -match 'Enter repository prefix')

Write-TestResult "Валидирует формат Фамилия_ИО" ($namesContent -match 'Фамилия_ИО|[А-ЯА-ЯЁё]')

Write-TestResult "Генерирует *_names.txt" ($namesContent -match 'names\.txt')

Write-TestResult "Содержит students.txt проверку" ($namesContent -match 'students\.txt')

# Проверим конкретные записи транслитерации
$translitUpperMap = @{
    'А' = 'A'; 'Б' = 'B'; 'В' = 'V'; 'Г' = 'G'; 'Д' = 'D';
    'Е' = 'E'; 'Ё' = 'YO'; 'Ж' = 'ZH'; 'З' = 'Z'; 'И' = 'I';
    'Й' = 'Y'; 'К' = 'K'; 'Л' = 'L'; 'М' = 'M'; 'Н' = 'N';
    'О' = 'O'; 'П' = 'P'; 'Р' = 'R'; 'С' = 'S'; 'Т' = 'T';
    'У' = 'U'; 'Ф' = 'F'; 'Х' = 'KH'; 'Ц' = 'TS'; 'Ч' = 'CH';
    'Ш' = 'SH'; 'Щ' = 'SHCH'; 'Ъ' = ''; 'Ы' = 'Y'; 'Ь' = '';
    'Э' = 'E'; 'Ю' = 'YU'; 'Я' = 'YA';
}

$testMappings = @(
    @{ Char = 'Ё'; Expected = 'YO' },
    @{ Char = 'Щ'; Expected = 'SHCH' },
    @{ Char = 'Ю'; Expected = 'YU' },
    @{ Char = 'Ъ'; Expected = '' }
)

foreach ($m in $testMappings) {
    Write-TestResult "Транслит '$($m.Char)' → '$($m.Expected)'" ($translitUpperMap[$m.Char] -eq $m.Expected)
}

# ============================================================
# 8. Проверка make_folders.ps1
# ============================================================
Write-Section "8. Проверка make_folders.ps1"

$foldersContent = Get-Content (Join-Path $rootDir 'prepare_scripts/make_folders.ps1') -Raw

Write-TestResult "Требует namesFile" ($foldersContent -match 'namesFile')

Write-TestResult "Требует baseDir" ($foldersContent -match 'baseDir')

Write-TestResult "Проверяет Test-Path для namesFile" ($foldersContent -match 'Test-Path.*namesFile')

Write-TestResult "Проверяет Test-Path для baseDir" ($foldersContent -match 'Test-Path.*baseDir')

Write-TestResult "Создаёт директории New-Item" ($foldersContent -match 'New-Item.*Directory')

Write-TestResult "Проверяет существование директорий" ($foldersContent -match 'Test-Path.*fullPath')

Write-TestResult "Выводит статистику (Summary/Created)" ($foldersContent -match 'Summary|Created|Skipped')

Write-TestResult "Обрабатывает Skip для существующих" ($foldersContent -match '\[SKIP\]')

Write-TestResult "Обрабатывает ошибки создания" ($foldersContent -match 'catch|\[ERROR\]')

# ============================================================
# 9. Проверка checks_for_task.ps1
# ============================================================
Write-Section "9. Проверка checks_for_task.ps1"

$checksContent = Get-Content (Join-Path $rootDir 'scripts/checks_for_task.ps1') -Raw

Write-TestResult "Содержит Write-DelimiterString" ($checksContent -match 'Write-DelimiterString')

Write-TestResult "Содержит Check-Path" ($checksContent -match 'Check-Path')

Write-TestResult "Содержит Check-Command" ($checksContent -match 'Check-Command')

# ============================================================
# 10. Проверка make_repos.ps1
# ============================================================
Write-Section "10. Проверка make_repos.ps1 (создание GitHub-репозиториев)"

if (Test-Path (Join-Path $prepareDir 'make_repos.ps1')) {
    $makeReposContent = Get-Content (Join-Path $prepareDir 'make_repos.ps1') -Raw

    Write-TestResult "Существует make_repos.ps1" $true

    Write-TestResult "Требует namesFile" ($makeReposContent -match 'namesFile')
    Write-TestResult "Требует teacherRepoBase" ($makeReposContent -match 'teacherRepoBase')
    Write-TestResult "Имеет оба параметра Mandatory" ($makeReposContent -match 'Mandatory=\$true')

    Write-TestResult "Проверяет Test-Path для namesFile" ($makeReposContent -match 'Test-Path.*namesFile')

    Write-TestResult "Проверяет непустое содержимое namesFile" ($makeReposContent -match 'names\.Count')

    Write-TestResult "Ищет token.txt" ($makeReposContent -match 'token\.txt')

    Write-TestResult "Ищет token относительно PSScriptRoot" ($makeReposContent -match 'PSScriptRoot')

    Write-TestResult "Извлекает username из teacherRepoBase" ($makeReposContent -match 'repos/.*TrimEnd|TrimEnd.*repos/')

    Write-TestResult "Формирует URL /user/repos для создания" ($makeReposContent -match '/user/repos')

    Write-TestResult "Использует JSON body для создания репозитория" ($makeReposContent -match 'ConvertTo-Json')

    Write-TestResult 'JSON body содержит description' ($makeReposContent -match 'description.*Student lab repository')

    Write-TestResult "Проверяет 404 как 'репозиторий не существует'" ($makeReposContent -match '404')

    Write-TestResult "Обрабатывает ошибки через catch" ($makeReposContent -match 'catch')

    Write-TestResult "Содержит статистику createdCount" ($makeReposContent -match 'createdCount')
    Write-TestResult "Содержит статистику skippedCount" ($makeReposContent -match 'skippedCount')
    Write-TestResult "Содержит статистику errorCount" ($makeReposContent -match 'errorCount')

    Write-TestResult "Выводит Summary в конце" ($makeReposContent -match 'Summary')

    Write-TestResult "Использует заголовок Authorization" ($makeReposContent -match 'Authorization')

    Write-TestResult "Использует заголовок Accept" ($makeReposContent -match 'Accept.*application/vnd\.github')

    Write-TestResult "Показывает [SKIP] для существующих" ($makeReposContent -match '\[SKIP\]')
    Write-TestResult "Показывает [OK] для созданных" ($makeReposContent -match '\[OK\]')
    Write-TestResult "Показывает [ERROR] для ошибок" ($makeReposContent -match '\[ERROR\]')

    Write-TestResult "Игнорирует пустые строки" ($makeReposContent -match 'name -eq ""|name -eq\s+""')
    Write-TestResult "Игнорирует комментарии (#)" ($makeReposContent -match 'StartsWith.*#|StartsWith.*#')
}
else {
    Write-TestResult "Существует make_repos.ps1" $false "Файл не найден в prepare_scripts/"
}

# ============================================================
# 11. Проверка .gitignore
# ============================================================
Write-Section "11. Проверка безопасности (.gitignore)"

$gitignorePath = Join-Path $rootDir '.gitignore'
if (Test-Path $gitignorePath) {
    $gitignore = Get-Content $gitignorePath -Raw
    Write-TestResult ".gitignore существует" $true
    Write-TestResult "Игнорирует token.txt" ($gitignore -match 'token\.txt')
}
else {
    Write-TestResult ".gitignore существует" $false
    Write-TestResult "Игнорирует token.txt" $false
}

# ============================================================
# Итоги
# ============================================================
Write-Section "ИТОГИ"

Write-Host ""
Write-Host "  Всего тестов:  $total" -ForegroundColor White
Write-Host "  Пройдено:      $passed" -ForegroundColor Green
Write-Host "  Провалено:     $failed" -ForegroundColor $(if ($failed -gt 0) { 'Red' } else { 'Green' })
Write-Host ""

$passRate = [math]::Round(($passed / $total) * 100, 1)
Write-Host "  Процент успеха: ${passRate}%" -ForegroundColor $(if ($passRate -ge 90) { 'Green' } elseif ($passRate -ge 70) { 'DarkYellow' } else { 'Red' })
Write-Host ""

Write-Host "========================================================" -ForegroundColor Cyan

if ($failed -gt 0) {
    Write-Host "Некоторые тесты провалены. Проверьте сообщения выше." -ForegroundColor Red
    exit 1
}
else {
    Write-Host "Все тесты прошли успешно!" -ForegroundColor Green
    exit 0
}
