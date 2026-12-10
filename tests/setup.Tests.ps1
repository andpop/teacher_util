<#
.SYNOPSIS
    Общие хелперы, моки и утилиты для тестирования скриптов teacher_util.

.DESCRIPTION
    Содержит функции для:
    - Мокирования консольного ввода ([Console]::ReadLine)
    - Создания временного тестового окружения
    - Подчистки тестовых файлов после прогона
    - Проверяек загрузки config.json и базовой валидации
#>

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $here

# ============================================================
# Мокирование консольного ввода
# ============================================================

<#
.SYNOPSIS
    Создаёт очередь моков для [Console]::ReadLine.

.DESCRIPTION
    Позволяет задать последовательность строк, которые будут
    возвращаться при каждом вызове [Console]::ReadLine внутри
    Test-Block. После использования вызывает Release-MockConsoleInput
    для освобождения очереди.

.PARAMETER Lines
    Массив строк для последовательного возврата.

.EXAMPLE
    Mock-ConsoleInput '1', '3'
    # Запускает тестируем код, который читает '1', затем '3'
#>
function Global:Mock-ConsoleInput {
    param([string[]]$Lines)
    $script:MockInputQueue = [System.Collections.Generic.Queue[string]]::new($Lines)

    Mock -Name ConsoleInput-Mock -ModuleName Pester {
        if ($script:MockInputQueue.Count -gt 0) {
            return $script:MockInputQueue.Dequeue()
        }
        return ''
    } -Command
}

<#
.SYNOPSIS
    Сбрасывает моки консоли и очищает очередь.
#>
function Global:Release-MockConsoleInput {
    param()
    Remove-Module -Name ConsoleInput-Mock -Force -ErrorAction SilentlyContinue
    Remove-Variable -Name MockInputQueue -Scope Script -ErrorAction SilentlyContinue
}

# ============================================================
# Тестовое окружение
# ============================================================

<#
.SYNOPSIS
    Создаёт временную структуру директорий для тестов.

.DESCRIPTION
    Создаёт:
    - Тестовый каталог в $env:TEMP/teacher_util_test_XXXXX
    - Тестовый config.json с ссылкой на него
    - Несколько поддиректорий-«студентов»
    - Пустой token.txt (для предотвращения ошибки отсутствия токена)

.EXAMPLE
    $testEnv = New-TestEnvironment
    # ... тесты ...
    Remove-TestEnvironment $testEnv
#>
function Global:New-TestEnvironment {
    param()
    $testDir = Join-Path $env:TEMP "teacher_util_test_$([System.IO.Path]::GetRandomFileName())"
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null

    $testConfig = @{
        baseStudentDir = $testDir
        teacherRepo    = "https://api.github.com/repos/test/test"
    } | ConvertTo-Json

    $testConfigPath = Join-Path $testDir 'config.json'
    $testConfig | Out-File -FilePath $testConfigPath -Encoding utf8

    # Создаём тестовые поддиректории студентов
    @('Student_Alpha', 'Student_Beta', 'Student_Gamma') | ForEach-Object {
        New-Item -ItemType Directory -Path (Join-Path $testDir $_) -Force | Out-Null
    }

    # Создаём Checks поддиректорию
    $checksDir = Join-Path $testDir 'Checks'
    New-Item -ItemType Directory -Path $checksDir -Force | Out-Null

    # Создаём пустой token.txt
    '' | Out-File -FilePath (Join-Path $testDir 'token.txt') -Encoding utf8

    return @{
        Root      = $testDir
        Config    = $testConfigPath
        Students  = @('Student_Alpha', 'Student_Beta', 'Student_Gamma')
    }
}

<#
.SYNOPSIS
    Удаляет тестовое окружение.

.PARAMETER Env
    Объект, возвращённый New-TestEnvironment.
#>
function Global:Remove-TestEnvironment {
    param([hashtable]$Env)
    if (Test-Path $Env.Root) {
        Remove-Item -Path $Env.Root -Recurse -Force
    }
}

# ============================================================
# Хелперы для тестирования конфигурации
# ============================================================

<#
.SYNOPSIS
    Проверяет, что config.json существует и может быть распарсен.
#>
function Global:Test-ConfigFile {
    param([string]$ConfigPath)

    $result = @{
        Exists    = Test-Path $ConfigPath
        Parseable = $false
        BaseDir   = $null
        Teacher   = $null
    }

    if ($result.Exists) {
        try {
            $config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
            $result.Parseable = $true
            $result.BaseDir   = $config.baseStudentDir
            $result.Teacher   = $config.teacherRepo
        }
        catch {
            $result.Error = $_.Exception.Message
        }
    }

    return $result
}

<#
.SYNOPSIS
    Проверяет, что директория содержит ожидаемые поддиректории.
#>
function Global:Test-StudentDirectories {
    param(
        [string]$BaseDir,
        [string[]]$ExpectedNames
    )

    $result = @{
        BaseDirFound  = Test-Path $BaseDir
        SubDirectories = @()
        ExpectedFound  = @()
        ExpectedMissing = @()
    }

    if ($result.BaseDirFound) {
        $result.SubDirectories = Get-ChildItem -Path $BaseDir -Attributes Directory |
            ForEach-Object { $_.Name }

        foreach ($name in $ExpectedNames) {
            if ($result.SubDirectories -contains $name) {
                $result.ExpectedFound += $name
            }
            else {
                $result.ExpectedMissing += $name
            }
        }
    }

    return $result
}
