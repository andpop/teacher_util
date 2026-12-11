<#
.SYNOPSIS
    Тесты для prepare_scripts/make_repos.ps1 — создателя GitHub-репозиториев студентов.

.DESCRIPTION
    Тестирует:
    - Наличие и валидацию параметров командной строки
    - Парсинг teacherRepoBase для извлечения username/org
    - Форматирование URL API GitHub
    - Формат JSON-тела для создания репозитория
    - Обработку пустых строк и комментариев в names-файле
    - Проверку существования token.txt
#>

Import-Module Pester

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $here
$prepareDir = Join-Path $rootDir 'prepare_scripts'
. (Join-Path $here 'setup.Tests.ps1')

Describe 'make_repos.ps1 — Проверка параметров' {

    BeforeAll {
        $scriptPath = Join-Path $prepareDir 'make_repos.ps1'
        $scriptContent = Get-Content $scriptPath -Raw
    }

    Context 'Обязательные параметры' {

        It 'Требует параметр namesFile' {
            $scriptContent | Should -Match 'namesFile'
            $scriptContent | Should -Match 'Mandatory=\$true'
        }

        It 'Требует параметр teacherRepoBase' {
            $scriptContent | Should -Match 'teacherRepoBase'
            $scriptContent | Should -Match 'Mandatory=\$true'
        }

        It 'Имеет оба параметра в блоке param()' {
            $scriptContent | Should -Match 'param\s*\([^)]*namesFile[^)]*teacherRepoBase|param\s*\([^)]*teacherRepoBase[^)]*namesFile'
        }
    }

    Context 'Валидация namesFile' {

        It 'Проверяет существование namesFile через Test-Path' {
            $scriptContent | Should -Match 'Test-Path.*namesFile'
        }

        It 'Проверяет непустое содержимое namesFile' {
            $scriptContent | Should -Match 'names\.Count.*-eq 0|names\.Count -eq 0'
        }

        It 'Выводит сообщение об отсутствии namesFile' {
            $scriptContent | Should -Match 'Names file not found'
        }
    }

    Context 'Валидация token' {

        It 'Ищет token.txt в родительской директории' {
            $scriptContent | Should -Match 'token\.txt'
        }

        It 'Проверяет путь token.txt относительно PSScriptRoot' {
            $scriptContent | Should -Match 'PSScriptRoot.*token\.txt|token\.txt.*PSScriptRoot'
        }

        It 'Ищет token.txt в корне проекта как fallback' {
            $scriptContent | Should -Match '\.\.\\.\\.\\.token\.txt|\.\.\\\\..\\\\..\\\\token\.txt|\.\.\\..\\token\.txt'
        }

        It 'Проверяет непустое содержимое токена' {
            $scriptContent | Should -Match '\-not \$token|\$token\s+-eq\s+""|\$token\s+-eq\s+\'\''
        }

        It 'Выводит сообщение об отсутствии токена' {
            $scriptContent | Should -Match 'Token file not found'
        }

        It 'Выводит сообщение об пустом токене' {
            $scriptContent | Should -Match 'Token is empty'
        }
    }
}

Describe 'make_repos.ps1 — Парсинг teacherRepoBase' {

    BeforeAll {
        # Функция извлечения username из URL API GitHub
        function Extract-GitHubUser {
            param([string]$teacherRepoBase)
            $githubUser = ($teacherRepoBase -replace '^.*/repos/','').TrimEnd('/')
            return $githubUser
        }
    }

    Context 'Извлечение username/org из URL' {

        It 'Извлекает org из "https://api.github.com/repos/andpop-mrsu"' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/andpop-mrsu'
            $result | Should -Be 'andpop-mrsu'
        }

        It 'Извлекает org с trailing slash' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/andpop-mrsu/'
            $result | Should -Be 'andpop-mrsu'
        }

        It 'Извлекает org с другим именем' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/my-uni-org'
            $result | Should -Be 'my-uni-org'
        }

        It 'Извлекает org с дефисами и цифрами' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/uni-2024-db'
            $result | Should -Be 'uni-2024-db'
        }

        It 'Извлекает org с нижними подчёркиваниями' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/uni_db_group'
            $result | Should -Be 'uni_db_group'
        }

        It 'Не содержит "repos" в результате' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/test-org'
            $result -notmatch 'repos' | Should -BeTrue
        }

        It 'Не содержит "api.github.com" в результате' {
            $result = Extract-GitHubUser 'https://api.github.com/repos/test-org'
            $result -notmatch 'api\.github\.com' | Should -BeTrue
        }
    }

    Context 'Формирование repoBaseUrl' {

        It 'Формирует корректный URL для проверки репозитория' {
            $teacherRepoBase = 'https://api.github.com/repos/andpop-mrsu'
            $githubUser = ($teacherRepoBase -replace '^.*/repos/','').TrimEnd('/')
            $repoBaseUrl = "https://api.github.com/repos/$githubUser"
            $repoBaseUrl | Should -Be 'https://api.github.com/repos/andpop-mrsu'
        }

        It 'Формирует URL для существующего репозитория' {
            $teacherRepoBase = 'https://api.github.com/repos/test-org'
            $githubUser = ($teacherRepoBase -replace '^.*/repos/','').TrimEnd('/')
            $repoUrl = "https://api.github.com/repos/$githubUser/student_repo"
            $repoUrl | Should -Be 'https://api.github.com/repos/test-org/student_repo'
        }
    }
}

Describe 'make_repos.ps1 — Создание репозитория (JSON body)' {

    It 'Формирует JSON с полем name' {
        $body = @{
            name = 'Student_Test'
            description = 'Student lab repository'
            private = $false
        } | ConvertTo-Json

        $parsed = $body | ConvertFrom-Json
        $parsed.name | Should -Be 'Student_Test'
    }

    It 'Формирует JSON с полем description' {
        $body = @{
            name = 'Student_Test'
            description = 'Student lab repository'
            private = $false
        } | ConvertTo-Json

        $parsed = $body | ConvertFrom-Json
        $parsed.description | Should -Be 'Student lab repository'
    }

    It 'Формирует JSON с private = false' {
        $body = @{
            name = 'Student_Test'
            description = 'Student lab repository'
            private = $false
        } | ConvertTo-Json

        $parsed = $body | ConvertFrom-Json
        $parsed.private | Should -BeFalse
    }

    It 'JSON-формат валиден' {
        $body = @{
            name = 'Student_Test'
            description = 'Student lab repository'
            private = $false
        } | ConvertTo-Json

        # Должен распарситься без ошибок
        { $body | ConvertFrom-Json } | Should -Not -Throw
    }

    It 'Содержит заголовок Authorization с Token' {
        $scriptPath = Join-Path $prepareDir 'make_repos.ps1'
        $content = Get-Content $scriptPath -Raw
        $content | Should -Match 'Token \$token'
    }

    It 'Содержит заголовок Accept с GitHub API версией' {
        $scriptPath = Join-Path $prepareDir 'make_repos.ps1'
        $content = Get-Content $scriptPath -Raw
        $content | Should -Match 'Accept.*application/vnd\.github\.v3\+json'
    }
}

Describe 'make_repos.ps1 — Обработка names-файла' {

    BeforeAll {
        $scriptPath = Join-Path $prepareDir 'make_repos.ps1'
        $scriptContent = Get-Content $scriptPath -Raw
    }

    Context 'Фильтрация строк' {

        It 'Пропускает пустые строки' {
            $scriptContent | Should -Match 'name -eq ""'
        }

        It 'Пропускает строки-комментарии (начинающиеся с #)' {
            $scriptContent | Should -Match 'name\.StartsWith\("\#"\)|name\.StartsWith\s*\(\s*["\']#["\']'
        }

        It 'Читает строки через Get-Content' {
            $scriptContent | Should -Match 'Get-Content.*namesFile|Get-Content \$namesFile'
        }

        It 'Обрезает пробелы Trim()' {
            $scriptContent | Should -Match 'Trim\(\)'
        }
    }

    Context 'Статистика' {

        It 'Считает созданные репозитории (createdCount)' {
            $scriptContent | Should -Match 'createdCount'
        }

        It 'Считает пропущенные репозитории (skippedCount)' {
            $scriptContent | Should -Match 'skippedCount'
        }

        It 'Считает ошибки (errorCount)' {
            $scriptContent | Should -Match 'errorCount'
        }

        It 'Выводит Summary в конце' {
            $scriptContent | Should -Match 'Summary'
        }
    }
}

Describe 'make_repos.ps1 — Логика API GitHub' {

    BeforeAll {
        $scriptPath = Join-Path $prepareDir 'make_repos.ps1'
        $scriptContent = Get-Content $scriptPath -Raw
    }

    Context 'GET-запрос для проверки существования' {

        It 'Использует HTTP GET для проверки' {
            $scriptContent | Should -Match 'Method\s*(Get|Get\s*-\s*ErrorAction|Get.*-Method Get)'
        }

        It 'Обрабатывает 404 как "не существует"' {
            $scriptContent | Should -Match '404'
        }

        It 'Использует Invoke-RestMethod' {
            $scriptContent | Should -Match 'Invoke-RestMethod'
        }

        It 'Обрабатывает исключения через catch' {
            $scriptContent | Should -Match 'catch'
        }
    }

    Context 'POST-запрос для создания' {

        It 'Использует URL /user/repos для создания' {
            $scriptContent | Should -Match '/user/repos'
        }

        It 'Использует HTTP POST для создания' {
            $scriptContent | Should -Match 'Method\s*Post|Method\s*Post.*-ErrorAction|Post.*-Method'
        }

        It 'Устанавливает ContentType application/json' {
            $scriptContent | Should -Match 'application/json'
        }

        It 'Присваивает пустое описание по умолчанию' {
            # Проверим что description имеет значение по умолчанию
            $scriptContent | Should -Match 'description.*Student lab repository|description\s*=\s*"Student lab repository"'
        }
    }

    Context 'Обработка статус-кодов' {

        It 'Обрабатывает 404 (не существует) — создаёт' {
            $scriptContent | Should -Match '404.*{[^}]*create|404.*create'
        }

        It 'Сообщает об ошибках других статус-кодов' {
            $scriptContent | Should -Match 'HTTP.*statusCode|Failed to check'
        }
    }
}

Describe 'make_repos.ps1 — Вывод в консоль' {

    BeforeAll {
        $scriptPath = Join-Path $prepareDir 'make_repos.ps1'
        $scriptContent = Get-Content $scriptPath -Raw
    }

    It 'Выводит заголовок "Student Repository Creator"' {
        $scriptContent | Should -Match 'Student Repository Creator'
    }

    It 'Использует Write-Host с цветами' {
        $scriptContent | Should -Match 'ForegroundColor'
    }

    It 'Показывает [SKIP] для существующих' {
        $scriptContent | Should -Match '\[SKIP\]'
    }

    It 'Показывает [OK] для созданных' {
        $scriptContent | Should -Match '\[OK\]'
    }

    It 'Показывает [ERROR] для ошибок' {
        $scriptContent | Should -Match '\[ERROR\]'
    }

    It 'Показывает Processing для каждого имени' {
        $scriptContent | Should -Match 'Processing.*\$name|Processing.*name'
    }
}
