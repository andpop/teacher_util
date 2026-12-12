<#
.SYNOPSIS
    Тесты для prepare_scripts/link_repos.ps1 — связывания локальных репозиториев с GitHub.
#>

Import-Module Pester

Describe 'link_repos.ps1 — Проверка файла' {

    BeforeAll {
        $scriptContent = [System.IO.File]::ReadAllText('/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1')
    }

    Context 'Существование файла' {

        It 'Существует link_repos.ps1' {
            Test-Path '/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1' | Should -BeTrue
        }
    }

    Context 'Чтение конфигурации' {

        It 'Загружает config.json' {
            $scriptContent | Should -Match 'config\.json'
        }

        It 'Читает baseStudentDir из config' {
            $scriptContent | Should -Match 'baseStudentDir'
        }

        It 'Читает teacher_git_profile из config' {
            $scriptContent | Should -Match 'teacher_git_profile'
        }

        It 'Читает teacher_email из config' {
            $scriptContent | Should -Match 'teacher_email'
        }

        It 'Загружает токен из token.txt' {
            $scriptContent | Should -Match 'token\.txt'
        }
    }
}

Describe 'link_repos.ps1 — Формирование URL remote' {

    BeforeAll {
        $scriptContent = [System.IO.File]::ReadAllText('/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1')
    }

    Context 'SSH URL' {

        It 'Формирует URL с SSH профилем' {
            $scriptContent | Should -Match 'teacherGitProfile'
        }

        It 'Формирует URL с суффиксом .git' {
            $scriptContent | Should -Match '\.git'
        }
    }

    Context 'Git remote команды' {

        It 'Использует git remote add' {
            $scriptContent | Should -Match 'git remote add'
        }

        It 'Использует git remote set-url' {
            $scriptContent | Should -Match 'git remote set-url'
        }

        It 'Использует git remote' {
            $scriptContent | Should -Match 'git remote'
        }

        It 'Устанавливает remote teacher' {
            $scriptContent | Should -Match 'teacher'
        }
    }

    Context 'Git команды' {

        It 'Использует git config user.email' {
            $scriptContent | Should -Match 'git config user\.email'
        }

        It 'Использует git init' {
            $scriptContent | Should -Match 'git init'
        }

        It 'Использует git fetch' {
            $scriptContent | Should -Match 'git fetch'
        }

        It 'Использует git checkout' {
            $scriptContent | Should -Match 'git checkout'
        }
    }
}

Describe 'link_repos.ps1 — Логика обработки' {

    BeforeAll {
        $scriptContent = [System.IO.File]::ReadAllText('/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1')
    }

    Context 'Инициализация' {

        It 'Проверяет наличие .git' {
            $scriptContent | Should -Match '\.git'
        }

        It 'Использует git init' {
            $scriptContent | Should -Match 'git init'
        }
    }

    Context 'Обработка remote' {

        It 'Добавляет remote' {
            $scriptContent | Should -Match 'git remote add teacher'
        }

        It 'Обновляет URL remote' {
            $scriptContent | Should -Match 'git remote set-url teacher'
        }
    }

    Context 'Fetch и checkout' {

        It 'Выполняет git fetch teacher' {
            $scriptContent | Should -Match 'git fetch teacher'
        }

        It 'Создаёт ветку master' {
            $scriptContent | Should -Match 'git checkout'
        }

        It 'Использует teacher/master' {
            $scriptContent | Should -Match 'teacher/master'
        }
    }

    Context 'GitHub API' {

        It 'Проверяет через API' {
            $scriptContent | Should -Match 'api\.github\.com|Invoke-RestMethod'
        }

        It 'Обрабатывает 404' {
            $scriptContent | Should -Match '404'
        }

        It 'Выводит [WARN]' {
            $scriptContent | Should -Match '\[WARN\]'
        }
    }
}

Describe 'link_repos.ps1 — Выбор каталога' {

    BeforeAll {
        $scriptContent = [System.IO.File]::ReadAllText('/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1')
    }

    Context 'Список подкаталогов' {

        It 'Использует Get-ChildItem' {
            $scriptContent | Should -Match 'Get-ChildItem.*Attributes Directory'
        }

        It 'Проверяет Count' {
            $scriptContent | Should -Match '\.Count'
        }

        It 'Выводит нумерованный список' {
            $scriptContent | Should -Match '\$i'
        }
    }

    Context 'Выбор пользователя' {

        It 'Запрашивает номер' {
            $scriptContent | Should -Match 'Select directory|directory number'
        }

        It 'Поддерживает выход по q' {
            $scriptContent | Should -match "\-eq 'q'"
        }

        It 'Валидирует через TryParse' {
            $scriptContent | Should -Match 'TryParse'
        }
    }

    Context 'Обработка выбора' {

        It 'Формирует путь' {
            $scriptContent | Should -Match 'Join-Path'
        }

        It 'Получает список студентов' {
            $scriptContent | Should -Match 'Get-ChildItem'
        }
    }
}

Describe 'link_repos.ps1 — Статистика и ошибки' {

    BeforeAll {
        $scriptContent = [System.IO.File]::ReadAllText('/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1')
    }

    Context 'Статистика' {

        It 'Считает linkedCount' {
            $scriptContent | Should -Match 'linkedCount'
        }

        It 'Считает errorCount' {
            $scriptContent | Should -Match 'errorCount'
        }

        It 'Считает warningsCount' {
            $scriptContent | Should -Match 'warningsCount'
        }

        It 'Выводит Summary' {
            $scriptContent | Should -Match 'Summary'
        }

        It 'Выводит Linked' {
            $scriptContent | Should -Match 'Linked'
        }

        It 'Выводит Warnings' {
            $scriptContent | Should -Match 'Warnings'
        }
    }

    Context 'Обработка ошибок' {

        It 'Обрабатывает через catch' {
            $scriptContent | Should -Match 'catch'
        }

        It 'Выводит [ERROR]' {
            $scriptContent | Should -Match '\[ERROR\]'
        }

        It 'Выводит [OK]' {
            $scriptContent | Should -Match '\[OK\]'
        }
    }

    Context 'Возврат в каталог' {

        It 'Использует Set-Location' {
            $scriptContent | Should -Match 'Set-Location'
        }
    }
}

Describe 'link_repos.ps1 — Логические паттерны' {

    BeforeAll {
        $scriptContent = [System.IO.File]::ReadAllText('/home/andrey/projects/teacher_util/prepare_scripts/link_repos.ps1')
    }

    Context 'Цикл' {

        It 'Использует foreach' {
            $scriptContent | Should -Match 'foreach'
        }

        It 'Использует .Name' {
            $scriptContent | Should -Match '\.Name'
        }
    }

    Context 'Консольный вывод' {

        It 'Использует ForegroundColor' {
            $scriptContent | Should -Match 'ForegroundColor'
        }

        It 'Показывает заголовок' {
            $scriptContent | Should -Match 'Link Local Repositories to GitHub'
        }

        It 'Показывает Selected' {
            $scriptContent | Should -Match 'Selected'
        }

        It 'Использует darkGray' {
            $scriptContent | Should -Match 'darkGray'
        }
    }
}
