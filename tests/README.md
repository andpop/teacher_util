# Тесты Teacher Utility

## Требования

- **PowerShell 7+** (`pwsh`)
- **Pester 5.x** — фреймворк для тестирования PowerShell

## Установка Pester

Если Pinger не установлен, выполните:

```powershell
Install-Module -Name Pester -Force -Scope CurrentUser -SkipPublisherCheck
```

Проверить версию:

```powershell
Get-Module -ListAvailable Pester | Select-Object Name, Version
```

## Структура тестов

```
tests/
├── README.md                   # Этот файл
├── setup.Tests.ps1             # Общие хелперы, моки, утилиты
├── main.Tests.ps1              # Тесты для main.ps1
├── prepare_main.Tests.ps1      # Тесты для prepare_main.ps1 и prepare_scripts/
├── make_repos.Tests.ps1        # Тесты для make_repos.ps1
├── run_tests.ps1               # Автономный запускатель (без Pester)
```

## Запуск тестов

### Запустить все тесты

```powershell
pwsh -Command "Invoke-Pester -Path './tests' -Output Detailed"
```

### Запустить конкретный файл тестов

```powershell
# Тесты для main.ps1
pwsh -Command "Invoke-Pester -Path './tests/main.Tests.ps1' -Output Detailed"

# Тесты для prepare_main.ps1
pwsh -Command "Invoke-Pester -Path './tests/prepare_main.Tests.ps1' -Output Detailed"
```

### Запустить через интерактивный режим

```powershell
cd /home/andrey/projects/teacher_util
pwsh
Invoke-Pester -Path './tests' -Output Detailed
```

### Дополнительные флаги

```powershell
# Только проваленные тесты
Invoke-Pester -Path './tests' -PassThru

# Тесты с покрытием (coverage)
Invoke-Pester -Path './tests' -CodeCoverage './scripts/*.ps1', './prepare_scripts/*.ps1' -CodeCoverageOutputFile ./tests/coverage.xml

# Верbose-вывод
Invoke-Pester -Path './tests' -Verbose
```

## Что тестируется

### main.Tests.ps1

| Сценарий | Описание |
|---|---|
| **Загрузка конфигурации** | Проверка существования и парсинга `config.json` |
| **Директории студентов** | Валидация наличия подкаталогов студентов в `baseStudentDir` |
| **Пустая директория** | Корректная обработка отсутствия подкаталогов |
| **Дочерние скрипты** | Проверка существования `check_prs.ps1`, `pr_stat.ps1`, `repo_stat.ps1` |
| **Параметры скриптов** | Проверка наличия обязательных параметров |
| **Логика меню** | Парсинг ввода, валидация чисел, обработка `q`/`Q` |
| **Маппинг действий** | Проверка соответствия пунктов меню путям к скриптам |
| **Интеграция** | Полный путь `config.json` → директория студентов |

### prepare_main.Tests.ps1

| Сценарий | Описание |
|---|---|
| **Загрузка конфигурации** | Валидация `config.json` для prepare_main |
| **Маппинг меню** | Проверка соответствия пунктов меню скриптам подготовки |
| **Таблица транслитерации** | Проверка всех записей карт транслитерации (верхний/нижний регистр) |
| **Твёрдый/мягкий знаки** | Проверка пустого преобразования `Ъ` и `ь` |
| **Полнота покрытия** | Все буквы русского алфавита присутствуют в картах |
| **Транслитерация имён** | Сохранение регистра, корректность преобразования |
| **Валидация формата** | Регулярные выражения для `Фамилия_ИО`, пустых строк |
| **Параметры make_folders** | Обязательные параметры `namesFile` и `baseDir` |
| **Создание директорий** | Создание новых, пропуск существующих |
| **Статистика создания** | Вывод Summary с подсчётом Created/Skipped |
| **Обработка students.txt** | Проверка формата, игнорирование комментариев |
| **Генерация выходных файлов** | Корректность формирования `*_names.txt` |

### make_repos.Tests.ps1

| Сценарий | Описание |
|---|---|
| **Параметры командной строки** | namesFile, teacherRepoBase — обязательные |
| **Валидация namesFile** | Test-Path, непустое содержимое, сообщения об ошибках |
| **Валидация token** | Поиск token.txt, проверка непустоты, fallback-пути |
| **Парсинг teacherRepoBase** | Извлечение username/org из URL API GitHub |
| **Формирование URL** | repoBaseUrl для проверки, проверка существования |
| **JSON body создания** | name, description, private — формат валиден |
| **Заголовки API** | Authorization (Token), Accept (v3+json) |
| **Обработка строк** | Пропуск пустых строк и комментариев (#) |
| **Статистика** | createdCount, skippedCount, errorCount, Summary |
| **GET-запрос проверки** | HTTP GET, обработка 404, Invoke-RestMethod, catch |
| **POST-запрос создания** | URL /user/repos, HTTP POST, application/json |
| **Консольный вывод** | Write-Host с цветами, [SKIP]/[OK]/[ERROR] |

### setup.Tests.ps1

| Функция | Описание |
|---|---|
| `Mock-ConsoleInput` | Мокирование `[Console]::ReadLine` |
| `Release-MockConsoleInput` | Сброс моков консоли |
| `New-TestEnvironment` | Создание временного тестового окружения |
| `Remove-TestEnvironment` | Очистка тестового окружения |
| `Test-ConfigFile` | Валидация `config.json` |
| `Test-StudentDirectories` | Проверка наличия поддиректорий студентов |

## Тестовое окружение

Функция `New-TestEnvironment` автоматически:

1. Создаёт временную директорию в `$env:TEMP/teacher_util_test_XXXXX`
2. Генерирует тестовый `config.json`
3. Создаёт поддиректории-«студентов»
4. Создаёт `Checks/` директорию
5. Создаёт пустой `token.txt`

После тестов обязательно вызывайте `Remove-TestEnvironment` в блоке `AfterAll`.

## Пример вывода

```
Describing prepare_names.ps1 — Валидация формата имени студента
  [+] Принимает формат "Фамилия_ИО" (кириллица) 35ms
  [+] Принимает формат "Фамилия_ИО" (латиница для тестовых данных) 2ms
  [+] Отклоняет имя без подчёркивания 1ms
  [+] Отклоняет имя с лишним подчёркиванием 1ms
  [+] Отклоняет пустое имя 1ms
  [+] Префикс не может быть пустым 1ms

Tests completed in 1.23s
Tests: Passed 42, Failed 0, Pending 0, Skipped 0
```

## Troubleshooting

### Pinger не найден

```powershell
Install-Module Pester -Scope CurrentUser -Force
```

### Ошибка «скрипты отключены»

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

### Ошибки парсинга в тестах

Убедитесь, что используете **PowerShell 7+**:

```powershell
pwsh --version
```

## CI/CD

Для интеграции с CI/CD (GitHub Actions, GitLab CI):

```yaml
# Пример для GitHub Actions
- name: Run Pester tests
  run: pwsh -Command "Invoke-Pester -Path './tests' -Output Detailed"
```
