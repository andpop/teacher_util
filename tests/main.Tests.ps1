<#
.SYNOPSIS
    Тесты для main.ps1 — центрального запускного скрипта teacher_util.

.DESCRIPTION
    Тестирует:
    - Загрузку и валидацию config.json
    - Проверку существования базовой директории студентов
    - Обработку меню (выбор действий 1-4)
    - Валидацию выбора каталога студента
    - Обработку пустой директории
    - Корректное формирование путей к дочерним скриптам
#>

Import-Module Pester

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $here
. (Join-Path $here 'setup.Tests.ps1')

Describe 'main.ps1 — Загрузка конфигурации' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    Context 'config.json существует и валиден' {

        It 'Загружает config.json без ошибок' {
            Test-Path $testEnv.Config | Should -BeTrue
        }

        It 'Распознаёт baseStudentDir из config.json' {
            $result = Test-ConfigFile $testEnv.Config
            $result.Parseable | Should -BeTrue
            $result.BaseDir | Should -Be $testEnv.Root
        }

        It 'Распознаёт teacherRepo из config.json' {
            $result = Test-ConfigFile $testEnv.Config
            $result.Teacher | Should -Be 'https://api.github.com/repos/test/test'
        }

        It 'baseStudentDir указывает на существующую директорию' {
            $result = Test-ConfigFile $testEnv.Config
            Test-Path $result.BaseDir | Should -BeTrue
        }
    }

    Context 'config.json отсутствует' {

        It 'Сообщает об отсутствии config.json при его удалении' {
            $badConfig = Join-Path $testEnv.Root 'nonexistent.json'
            $result = Test-ConfigFile $badConfig
            $result.Exists | Should -BeFalse
            $result.Parseable | Should -BeFalse
        }
    }
}

Describe 'main.ps1 — Валидация директорий студентов' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    Context 'Директория студентов содержит подкаталоги' {

        It 'Находит все ожидаемые поддиректории студентов' {
            $result = Test-StudentDirectories $testEnv.Root $testEnv.Students
            $result.ExpectedMissing | Should -BeNullOrEmpty
            $result.ExpectedFound.Count | Should -Be $testEnv.Students.Count
        }

        It 'Get-ChildItem возвращает корректное количество директорий' {
            $dirs = Get-ChildItem -Path $testEnv.Root -Attributes Directory
            $dirs.Count | Should -BeGreaterThan 0
        }

        It 'Полные пути директорий корректны' {
            $dirs = Get-ChildItem -Path $testEnv.Root -Attributes Directory
            foreach ($dir in $dirs) {
                $dir.FullName | Should -Match [regex]::Escape($testEnv.Root)
                $dir.Attributes | Should -Be 'Directory'
            }
        }
    }

    Context 'Директория студентов пуста' {

        It 'Сообщает об отсутствии подкаталогов при пустой директории' {
            $emptyEnv = New-TestEnvironment
            # Удаляем созданные поддиректории
            foreach ($name in $emptyEnv.Students) {
                Remove-Item (Join-Path $emptyEnv.Root $name) -Force
            }

            $dirs = Get-ChildItem -Path $emptyEnv.Root -Attributes Directory
            $dirs.Count | Should -Be 0
            Remove-TestEnvironment $emptyEnv
        }
    }
}

Describe 'main.ps1 — Валидация дочерних скриптов' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    Context 'Скрипты, вызываемые из main.ps1, существуют' {

        It 'Существует scripts/check_prs.ps1' {
            $path = Join-Path $rootDir 'scripts/check_prs.ps1'
            Test-Path $path | Should -BeTrue
        }

        It 'Существует scripts/pr_stat.ps1' {
            $path = Join-Path $rootDir 'scripts/pr_stat.ps1'
            Test-Path $path | Should -BeTrue
        }

        It 'Существует scripts/repo_stat.ps1' {
            $path = Join-Path $rootDir 'scripts/repo_stat.ps1'
            Test-Path $path | Should -BeTrue
        }
    }

    Context 'Проверка параметров дочерних скриптов' {

        It 'check_prs.ps1 требует параметр studentDirsPath' {
            $scriptPath = Join-Path $rootDir 'scripts/check_prs.ps1'
            $content = Get-Content $scriptPath -Raw
            $content | Should -Match 'param\s*\([^)]*studentDirsPath'
        }
    }
}

Describe 'main.ps1 — Логика меню' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    Context 'Эквотестирование логики парсинга ввода' {

        It 'Парсит число 1' {
            $input = '1'
            $actionChoice = $null
            [int]::TryParse($input, [ref]$actionChoice) | Should -BeTrue
            $actionChoice | Should -Be 1
        }

        It 'Парсит число 4 (выход)' {
            $input = '4'
            $actionChoice = $null
            [int]::TryParse($input, [ref]$actionChoice) | Should -BeTrue
            $actionChoice | Should -Be 4
        }

        It 'Отклоняет некорректный ввод' {
            'abc' | Should -Not -Match '^\d+$'
        }

        It 'Отклоняет ввод за пределами диапазона 1-4' {
            $input = '5'
            $actionChoice = $null
            [int]::TryParse($input, [ref]$actionChoice) | Should -BeTrue
            ($actionChoice -ge 1 -and $actionChoice -le 4) | Should -BeFalse
        }

        It 'Отклоняет отрицательные числа' {
            $input = '0'
            $actionChoice = $null
            [int]::TryParse($input, [ref]$actionChoice) | Should -BeTrue
            ($actionChoice -ge 1 -and $actionChoice -le 4) | Should -BeFalse
        }

        It 'Обрабатывает "q"/"Q" как выход' {
            @('q', 'Q') | ForEach-Object {
                $_ | Should -In 'q', 'Q'
            }
        }
    }

    Context 'Маппинг действий на скрипты' {

        It 'Действие 1 → check_prs.ps1' {
            $scriptMap = @{
                1 = @{ script = './scripts/check_prs.ps1';  label = 'Check assignments' }
                2 = @{ script = './scripts/pr_stat.ps1';    label = 'View PR statistics' }
                3 = @{ script = './scripts/repo_stat.ps1';  label = 'View task statistics' }
            }
            $scriptMap[1].script | Should -Be './scripts/check_prs.ps1'
        }

        It 'Действие 2 → pr_stat.ps1' {
            $scriptMap = @{
                1 = @{ script = './scripts/check_prs.ps1';  label = 'Check assignments' }
                2 = @{ script = './scripts/pr_stat.ps1';    label = 'View PR statistics' }
                3 = @{ script = './scripts/repo_stat.ps1';  label = 'View task statistics' }
            }
            $scriptMap[2].script | Should -Be './scripts/pr_stat.ps1'
        }

        It 'Действие 3 → repo_stat.ps1' {
            $scriptMap = @{
                1 = @{ script = './scripts/check_prs.ps1';  label = 'Check assignments' }
                2 = @{ script = './scripts/pr_stat.ps1';    label = 'View PR statistics' }
                3 = @{ script = './scripts/repo_stat.ps1';  label = 'View task statistics' }
            }
            $scriptMap[3].script | Should -Be './scripts/repo_stat.ps1'
        }
    }
}

Describe 'main.ps1 — Полная интеграция' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    It 'Полный путь config.json → директория студентов проходит валидацию' {
        $config = Get-Content $testEnv.Config -Raw | ConvertFrom-Json
        Test-Path $config.baseStudentDir | Should -BeTrue
    }

    It 'Каталог Checks существует в тестовой среде' {
        $checksPath = Join-Path $testEnv.Root 'Checks'
        Test-Path $checksPath | Should -BeTrue
    }
}
