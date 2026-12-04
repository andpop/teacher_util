#!pwsh

$scriptDir = $PSScriptRoot
$studentsFile = Join-Path $scriptDir "students.txt"

# Проверка наличия students.txt
if (-not (Test-Path $studentsFile)) {
    Write-Host "ERROR: students.txt not found in $scriptDir" -ForegroundColor red
    Write-Host "Please create the file with student names in format: Фамилия_ИО (in Russian)" -ForegroundColor red
    exit 1
}

# Таблица транслитерации кириллицы (отдельно для прописных и строчных)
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

function ConvertTo-Translit {
    param([string]$text)
    $result = @()
    foreach ($char in $text.ToCharArray()) {
        $charStr = $char.ToString()
        # Прописная буква начинается с заглавной (проверяем по диапазону)
        if ($charStr -cmatch '^[А-ЯЁ]$') {
            # Прописная буква
            if ($translitUpperMap.ContainsKey($charStr)) {
                $result += $translitUpperMap[$charStr]
            }
            else {
                $result += $charStr
            }
        }
        else {
            # Строчная буква
            if ($translitLowerMap.ContainsKey($charStr)) {
                $result += $translitLowerMap[$charStr]
            }
            else {
                $result += $charStr
            }
        }
    }
    return [string]::Join('', $result)
}

# Запрос префикса
Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "         Student Repository Names Generator" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

$prefix = ""
do {
    Write-Host -NoNewline "Enter repository prefix (e.g. 304_DB): " -ForegroundColor cyan
    $input = [Console]::ReadLine()
    
    if (-not $input -or $input.Trim() -eq "") {
        Write-Host "Prefix cannot be empty. Try again." -ForegroundColor red
        continue
    }
    
    $prefix = $input.Trim()
} while (-not $prefix)

# Динамический выходной файл
$outputFile = Join-Path $scriptDir "${prefix}_names.txt"

Write-Host ""
Write-Host "Reading students from: $studentsFile" -ForegroundColor yellow

# Чтение и обработка студентов
$students = Get-Content $studentsFile
if ($students.Count -eq 0) {
    Write-Host "ERROR: students.txt is empty" -ForegroundColor red
    exit 1
}

$outputLines = @()
foreach ($student in $students) {
    $studentOriginal = $student
    $student = $student.Trim()

    # Пропускаем пустые строки и комментарии
    if ($student -eq "" -or $student.StartsWith('#')) {
        continue
    }

    # Разделяем Фамилия_ИО
    if ($student -notmatch '^[А-ЯА-ЯЁёA-Za-z]+_[А-ЯА-ЯЁёA-Za-z]+$') {
        Write-Host "  ${studentOriginal} => (skipped - invalid format)" -ForegroundColor darkYellow
        Write-Host "WARNING: Skipping invalid format: ${studentOriginal} (expected format: Фамилия_ИО)" -ForegroundColor red
        continue
    }

    $parts = $student.Split('_')
    $lastName = $parts[0]
    $initials = $parts[1]

    # Транслитерация
    $lastNameTranslit = ConvertTo-Translit $lastName
    $initialsTranslit = ConvertTo-Translit $initials

    # Формируем полное имя
    $fullName = "${prefix}_${lastNameTranslit}_${initialsTranslit}"
    $outputLines += $fullName

    # Выводим конвертацию
    Write-Host "  ${studentOriginal} => ${fullName}" -ForegroundColor darkGray
}

if ($outputLines.Count -eq 0) {
    Write-Host "ERROR: No valid students found" -ForegroundColor red
    exit 1
}

# Запись в файл
$outputLines | Out-File -FilePath $outputFile -Encoding utf8
Write-Host "========================================================" -ForegroundColor green
Write-Host " Generated ${prefix}_names.txt" -ForegroundColor green
Write-Host " Students: $($outputLines.Count)" -ForegroundColor green
Write-Host " File: $outputFile" -ForegroundColor green
Write-Host "========================================================" -ForegroundColor green
Write-Host ""
Write-Host "Contents:" -ForegroundColor yellow
foreach ($line in $outputLines) {
    Write-Host "  $line" -ForegroundColor darkGray
}
