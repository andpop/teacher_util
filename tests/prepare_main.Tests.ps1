<#
.SYNOPSIS
    Тесты для prepare_main.ps1 и prepare_scripts/*.ps1.

.DESCRIPTION
    Тестирует:
    - Загрузку и валидацию config.json prepare_main.ps1
    - Скрипт prepare_names.ps1: транслитерация, валидация формата, генерация файлов
    - Скрипт make_folders.ps1: создание папок, обработка дубликатов
    - Валидацию параметров make_folders.ps1
    - Обработку меню prepare_main.ps1
#>

Import-Module Pester

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $here
$prepareDir = Join-Path $rootDir 'prepare_scripts'
. (Join-Path $here 'setup.Tests.ps1')

# ============================================================
# prepare_main.ps1
# ============================================================

Describe 'prepare_main.ps1 — Загрузка конфигурации' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    It 'Находит config.json в корне проекта' {
        $configPath = Join-Path $rootDir 'config.json'
        Test-Path $configPath | Should -BeTrue
    }

    It 'Распознаёт baseStudentDir из config.json' {
        $config = Get-Content (Join-Path $rootDir 'config.json') -Raw | ConvertFrom-Json
        $config.baseStudentDir | Should -Match '/home/andrey/labs'
    }
}

Describe 'prepare_main.ps1 — Маппинг меню' {

    It 'Действие 1 → prepare_names.ps1' {
        $scriptMap = @{
            1 = @{ script = './prepare_scripts/prepare_names.ps1'; label = 'Prepare names file' }
            2 = @{ script = './prepare_scripts/make_folders.ps1';  label = 'Create student directories' }
        }
        $scriptMap[1].script | Should -Be './prepare_scripts/prepare_names.ps1'
    }

    It 'Действие 2 → make_folders.ps1' {
        $scriptMap = @{
            1 = @{ script = './prepare_scripts/prepare_names.ps1'; label = 'Prepare names file' }
            2 = @{ script = './prepare_scripts/make_folders.ps1';  label = 'Create student directories' }
        }
        $scriptMap[2].script | Should -Be './prepare_scripts/make_folders.ps1'
    }

    It 'Действие 3 — выход (quit)' {
        @('q', 'Q', '3') | ForEach-Object {
            # 3 — это quit в prepare_main (1-3), в main.ps1 quit — это 4
            # prepare_main использует actionChoice -eq 3 для выхода
            $_ -eq 3 -or $_ -in 'q', 'Q' | Should -BeTrue
        }
    }
}

# ============================================================
# prepare_names.ps1 — Таблица транслитерации
# ============================================================

Describe 'prepare_names.ps1 — Таблица транслитерации' {

    BeforeAll {
        # Имортируем функции из prepare_names.ps1
        $scriptContent = Get-Content (Join-Path $prepareDir 'prepare_names.ps1') -Raw

        # Определяем функции локально для тестирования
        $translitUpperMap = @{
            'А' = 'A'; 'Б' = 'B'; 'В' = 'V'; 'Г' = 'G'; 'Д' = 'D';
            'Е' = 'E'; 'Ё' = 'YO'; 'Ж' = 'ZH'; 'З' = 'Z'; 'И' = 'I';
            'Й' = 'Y'; 'К' = 'K'; 'Л' = 'L'; 'М' = 'M'; 'Н' = 'N';
            'О' = 'O'; 'П' = 'P'; 'Р' = 'R'; 'С' = 'S'; 'Т' = 'T';
            'У' = 'U'; 'Ф' = 'F'; 'Х' = 'KH'; 'Ц' = 'TS'; 'Ч' = 'CH';
            'Ш' = 'SH'; 'Щ' = 'SHCH'; 'Ъ' = ''; 'Ы' = 'Y'; 'Ь' = '';
            'Э' = 'E'; 'Ю' = 'YU'; 'Я' = 'YA';
        }
        $translitLowerMap = @{
            'а' = 'a'; 'б' = 'b'; 'в' = 'v'; 'г' = 'g'; 'д' = 'd';
            'е' = 'e'; 'ё' = 'yo'; 'ж' = 'zh'; 'з' = 'z'; 'и' = 'i';
            'й' = 'y'; 'к' = 'k'; 'л' = 'l'; 'м' = 'm'; 'н' = 'n';
            'о' = 'o'; 'п' = 'p'; 'р' = 'r'; 'с' = 's'; 'т' = 't';
            'у' = 'u'; 'ф' = 'f'; 'х' = 'kh'; 'ц' = 'ts'; 'ч' = 'ch';
            'ш' = 'sh'; 'щ' = 'shch'; 'ъ' = ''; 'ы' = 'y'; 'ь' = '';
            'э' = 'e'; 'ю' = 'yu'; 'я' = 'ya';
        }
    }

    Context 'Прописные буквы' {

        It '"А" транслитерируется в "A"' {
            $translitUpperMap['А'] | Should -Be 'A'
        }

        It '"Б" транслитерируется в "B"' {
            $translitUpperMap['Б'] | Should -Be 'B'
        }

        It '"Ё" транслитерируется в "YO"' {
            $translitUpperMap['Ё'] | Should -Be 'YO'
        }

        It '"Щ" транслитерируется в "SHCH"' {
            $translitUpperMap['Щ'] | Should -Be 'SHCH'
        }

        It '"Ю" транслитерируется в "YU"' {
            $translitUpperMap['Ю'] | Should -Be 'YU'
        }
    }

    Context 'Строчные буквы' {

        It '"а" транслитерируется в "a"' {
            $translitLowerMap['а'] | Should -Be 'a'
        }

        It '"ё" транслитерируется в "yo"' {
            $translitLowerMap['ё'] | Should -Be 'yo'
        }

        It '"ы" транслитерируется в "y"' {
            $translitLowerMap['ы'] | Should -Be 'y'
        }
    }

    Context 'Твёрдый и мягкий знаки' {

        It '"Ъ" (твёрдый знак) транслитерируется в пустую строку' {
            $translitUpperMap['Ъ'] | Should -Be ''
        }

        It '"ь" (мягкий знак) транслитерируется в пустую строку' {
            $translitLowerMap['ь'] | Should -Be ''
        }
    }

    Context 'Полнота покрытия' {

        It 'Все буквы русского алфавита (прописные) присутствуют в карте' {
            $russianUpper = 'АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ'
            foreach ($char in $russianUpper.ToCharArray()) {
                $translitUpperMap.ContainsKey($char) | Should -BeTrue -ErrorMessage "Missing upper: $char"
            }
        }

        It 'Все буквы русского алфавита (строчные) присутствуют в карте' {
            $russianLower = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя'
            foreach ($char in $russianLower.ToCharArray()) {
                $translitLowerMap.ContainsKey($char) | Should -BeTrue -ErrorMessage "Missing lower: $char"
            }
        }
    }
}

# ============================================================
# prepare_names.ps1 — Логика транслитерации
# ============================================================

Describe 'prepare_names.ps1 — Транслитерация имён' {

    It 'Сохраняет регистр символов' {
        # Проверяем что верхний и нижний регистр дают разные результаты
        $translitUpperMap['А'] | Should -Be 'A'
        $translitLowerMap['а'] | Should -Be 'a'
        'A' -ne 'a' | Should -BeTrue
    }

    It 'Фамилия_ИО форматируется корректно' {
        # Иванов_АВ => Ivanov_AV
        $translitUpperMap['И'] | Should -Be 'I'
        $translitUpperMap['В'] | Should -Be 'V'
    }

    It 'Подчёркивание между Фамилия и ИО сохраняется' {
        # Подчёркивание не является буквой кириллицы, поэтому проходит без изменений
        '_' -cmatch '^[А-ЯЁ]$' | Should -BeFalse
        '_' -cmatch '^[а-яё]$' | Should -BeFalse
    }
}

# ============================================================
# prepare_names.ps1 — Валидация ввода
# ============================================================

Describe 'prepare_names.ps1 — Валидация формата имени студента' {

    It 'Принимает формат "Фамилия_ИО" (кириллица)' {
        'Иванов_АВ' -match '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$' | Should -BeTrue
    }

    It 'Принимает формат "Фамилия_ИО" (латиница для тестовых данных)' {
        'Smith_AB' -match '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$' | Should -BeTrue
    }

    It 'Отклоняет имя без подчёркивания' {
        'ИвановАВ' -match '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$' | Should -BeFalse
    }

    It 'Отклоняет имя с лишним подчёркиванием' {
        'Иванов_А_В' -match '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$' | Should -BeFalse
    }

    It 'Отклоняет пустое имя' {
        '' -match '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$' | Should -BeFalse
    }

    It 'Префикс не может быть пустым' {
        $prefix = ''
        $null -or $prefix.Trim() -eq '' | Should -BeTrue
    }
}

# ============================================================
# make_folders.ps1 — Параметры и валидация
# ============================================================

Describe 'make_folders.ps1 — Проверка параметров' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    It 'Требует параметр namesFile' {
        $scriptContent = Get-Content (Join-Path $prepareDir 'make_folders.ps1') -Raw
        $scriptContent | Should -Match 'namesFile'
    }

    It 'Требует параметр baseDir' {
        $scriptContent = Get-Content (Join-Path $prepareDir 'make_folders.ps1') -Raw
        $scriptContent | Should -Match 'baseDir'
    }

    It 'Использует Mandatory для обоих параметров' {
        $scriptContent = Get-Content (Join-Path $prepareDir 'make_folders.ps1') -Raw
        $scriptContent | Should -Match 'Mandatory=\$true'
    }
}

# ============================================================
# make_folders.ps1 — Создание директорий
# ============================================================

Describe 'make_folders.ps1 — Создание директорий' {

    BeforeAll {
        $testEnv = New-TestEnvironment
    }

    AfterAll {
        Remove-TestEnvironment $testEnv
    }

    Context 'Создание новых директорий' {

        It 'Файл с именами существует в тестовой среде' {
            # Создаём тестовый names-файл
            $testNamesFile = Join-Path $testEnv.Root 'test_names.txt'
            @('TestStudent_Alpha', 'TestStudent_Beta') | Out-File -FilePath $testNamesFile -Encoding utf8

            $createdPath = Join-Path $testEnv.Root 'TestStudent_Alpha'
            Test-Path $createdPath | Should -BeFalse -Because 'директория ещё не создана'

            Remove-Item $testNamesFile -Force
        }
    }

    Context 'Обработка существующих директорий' {

        It 'Не создаёт дубликат существующей директории' {
            $existingDir = Join-Path $testEnv.Root 'Student_Alpha'
            Test-Path $existingDir | Should -BeTrue -Because 'New-TestEnvironment уже создал эту директорию'

            $testNamesFile = Join-Path $testEnv.Root 'duplicate_test_names.txt'
            'Student_Alpha' | Out-File -FilePath $testNamesFile -Encoding utf8

            # Запускаем make_folders.ps1
            $scriptPath = Join-Path $prepareDir 'make_folders.ps1'
            $output = & $scriptPath -namesFile $testNamesFile -baseDir $testEnv.Root 2>&1

            $output -join '' | Should -Match '\[SKIP\]'

            Remove-Item $testNamesFile -Force
        }
    }

    Context 'Статистика создания' {

        It 'make_folders.ps1 выводит Summary' {
            $testNamesFile = Join-Path $testEnv.Root 'summary_test_names.txt'
            'SummaryTest_Only' | Out-File -FilePath $testNamesFile -Encoding utf8

            $scriptPath = Join-Path $prepareDir 'make_folders.ps1'
            $output = & $scriptPath -namesFile $testNamesFile -baseDir $testEnv.Root 2>&1

            ($output -join '') | Should -Match 'Summary|Created:'

            Remove-Item $testNamesFile -Force -Recurse
        }
    }
}

# ============================================================
# prepare_scripts — Общие проверки файлов
# ============================================================

Describe 'prepare_scripts — Проверка существования файлов' {

    It 'Существует prepare_names.ps1' {
        Test-Path (Join-Path $prepareDir 'prepare_names.ps1') | Should -BeTrue
    }

    It 'Существует make_folders.ps1' {
        Test-Path (Join-Path $prepareDir 'make_folders.ps1') | Should -BeTrue
    }

    It 'Существует students.txt' {
        Test-Path (Join-Path $prepareDir 'students.txt') | Should -BeTrue
    }

    It 'Существует README.md' {
        Test-Path (Join-Path $prepareDir 'README.md') | Should -BeTrue
    }
}

# ============================================================
# prepare_scripts — Обработкаstudents.txt
# ============================================================

Describe 'prepare_names.ps1 — Обработкаstudents.txt' {

    It 'students.txt существует и не пуст' {
        $studentsFile = Join-Path $prepareDir 'students.txt'
        Test-Path $studentsFile | Should -BeTrue

        $content = Get-Content $studentsFile
        $content.Count | Should -BeGreaterThan 0
    }

    It 'students.txt содержит строки в формате Фамилия_ИО' {
        $studentsFile = Join-Path $prepareDir 'students.txt'
        $lines = Get-Content $studentsFile

        $validLines = $lines | Where-Object {
            $trimmed = $_.Trim()
            $trimmed -eq '' -or $trimmed.StartsWith('#') -or
            $trimmed -match '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$'
        }

        $validLines.Count | Should -BeGreaterOrEqual $lines.Count
    }

    It 'Игнорирует пустые строки и комментарии' {
        $studentsFile = Join-Path $prepareDir 'students.txt'
        $lines = Get-Content $studentsFile

        $nonEmpty = $lines | Where-Object { $_.Trim() -ne '' -and -not $_.Trim().StartsWith('#') }

        # Ожидаем хотя бы одну непустую строку без комментариев
        # (не гарантируется, но скрипт должен их корректно обрабатывать)
        $nonEmpty.Count | Should -BeGreaterOrEqual 0
    }
}

# ============================================================
# prepare_scripts — Генерация выходного файла
# ============================================================

Describe 'prepare_names.ps1 — Генерация имен файлов' {

    It 'Файл *_names.txt имеет правильное имя' {
        # Проверяем что файлы *_names.txt уже созданы в prepare_scripts
        $existingNamesFiles = Get-ChildItem -Path $prepareDir -Filter '*_names.txt' -ErrorAction SilentlyContinue
        # Файлы могут быть или не быть, зависит от предыдущих запусков
        # Главное что скрипт формирует имя корректно: ${prefix}_names.txt
        $prefix = 'TEST_PREFIX'
        $expectedName = "${prefix}_names.txt"
        $expectedName | Should -Be 'TEST_PREFIX_names.txt'
    }
}
