#!pwsh
param(
    [string]$dirIndex = ""
)

# Загружаем конфигурацию
$configPath = Join-Path $PSScriptRoot "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$baseStudentDir = $config.baseStudentDir
$teacherRepo = $config.teacherRepo

$headers = @{}
$token = ''
if (Test-Path (Join-Path $PSScriptRoot "token.txt")) {
    $token = (Get-Content (Join-Path $PSScriptRoot "token.txt") -Raw).Trim()
}
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

# Запрашиваем выбор подкаталога
Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "           Student Pull Requests Statistics" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

$studentDirs = Get-ChildItem $baseStudentDir -Attributes Directory

if ($studentDirs.Count -eq 0) {
    Write-Host "No subdirectories found in $baseStudentDir" -ForegroundColor red
    exit 1
}

Write-Host "Available student directories:" -ForegroundColor yellow
for ($i = 0; $i -lt $studentDirs.Count; $i++) {
    Write-Host "  $($i + 1). $($studentDirs[$i].Name)" -ForegroundColor darkGray
}
Write-Host ""

$selectedIndex = $null

if ($dirIndex -ne "") {
    if ([int]::TryParse($dirIndex, [ref]$selectedIndex)) {
        $selectedIndex--
        if ($selectedIndex -lt 0 -or $selectedIndex -ge $studentDirs.Count) {
            $selectedIndex = $null
        }
    }
}

if ($null -eq $selectedIndex) {
    do {
        $prompt = "Select directory number (1-$($studentDirs.Count)) or 'q' to quit: "
        Write-Host $prompt -NoNewline -ForegroundColor cyan
        $input = [Console]::ReadLine()

        if ($null -ne $input -and ($input -eq 'q' -or $input -eq 'Q')) {
            Write-Host "Cancelled." -ForegroundColor darkGray
            exit 0
        }

        if ([int]::TryParse($input, [ref]$selectedIndex)) {
            $selectedIndex--
            if ($selectedIndex -ge 0 -and $selectedIndex -lt $studentDirs.Count) {
                break
            }
        }
        Write-Host "Invalid selection. Please try again." -ForegroundColor red
    } while ($true)
}

$selectedDir = $studentDirs[$selectedIndex]
$studentDirsPath = $selectedDir.FullName

Write-Host ""
Write-Host "Selected: $studentDirsPath" -ForegroundColor green
Write-Host "========================================================" -ForegroundColor cyan

# Собираем данные для HTML-таблицы
$studentData = @()
$allPRNumbers = @()

# Получаем список студентов из выбранного каталога
$students = Get-ChildItem $studentDirsPath -Attributes Directory
$students | ForEach-Object {
    $studentName = $_.Name
    $studentRepo = "${teacherRepo}/${studentName}/pulls?state=all"

    try {
        $pullRequests = Invoke-RestMethod -Uri $studentRepo -Headers $headers -ErrorAction Stop
    }
    catch {
        return
    }

    if ($pullRequests.count -eq 0) { return }

    $activePRs = $pullRequests | Where-Object { $_.state -eq "open" }
    $mergedPRs = $pullRequests | Where-Object { $_.state -eq "closed" -and $_.merged_at -ne $null }
    $closedPRs = $pullRequests | Where-Object { $_.state -eq "closed" -and $_.merged_at -eq $null }

    if ($activePRs.count -gt 0 -or $mergedPRs.count -gt 0 -or $closedPRs.count -gt 0) {
        Write-Host "--------------------------------------------------------" -ForegroundColor yellow
        Write-Host " Student: $studentName" -ForegroundColor yellow
        Write-Host "--------------------------------------------------------" -ForegroundColor yellow

        $allPRNumbers += $activePRs | ForEach-Object { $_.number }
        $allPRNumbers += $mergedPRs | ForEach-Object { $_.number }
        $allPRNumbers += $closedPRs | ForEach-Object { $_.number }

        $sortedPRNumbers = $allPRNumbers | Sort-Object -Unique

        $row = [PSCustomObject]@{
            Repo      = $studentName
            ActivePRs = $activePRs
            MergedPRs = $mergedPRs
            ClosedPRs = $closedPRs
            AllPRs    = $pullRequests | Sort-Object { $_.number }
        }
        $studentData += $row

        Write-Host "  PRs: $($sortedPRNumbers -join ', ')" -ForegroundColor darkCyan

        if ($activePRs.count -gt 0) {
            Write-Host ""
            Write-Host "  [Active - $($( $activePRs ).count)] Open PRs" -ForegroundColor green
            Write-Host "  $('-' * 55)"
            foreach ($pr in $activePRs) {
                Write-Host "  #$($pr.number)  $($pr.created_at.ToString('dd.MM.yyyy'))  branch: $($pr.head.ref)  title: $($pr.title)" -ForegroundColor white
            }
        }

        if ($mergedPRs.count -gt 0) {
            Write-Host ""
            Write-Host "  [Merged - $($( $mergedPRs ).count)] Merged PRs" -ForegroundColor blue
            Write-Host "  $('-' * 55)"
            foreach ($pr in $mergedPRs) {
                Write-Host "  #$($pr.number)  $($pr.created_at.ToString('dd.MM.yyyy'))  branch: $($pr.head.ref)  title: $($pr.title)" -ForegroundColor darkGray
            }
        }

        if ($closedPRs.count -gt 0) {
            Write-Host ""
            Write-Host "  [Closed - $($( $closedPRs ).count)] Closed PRs" -ForegroundColor red
            Write-Host "  $('-' * 55)"
            foreach ($pr in $closedPRs) {
                Write-Host "  #$($pr.number)  $($pr.created_at.ToString('dd.MM.yyyy'))  branch: $($pr.head.ref)  title: $($pr.title)" -ForegroundColor darkRed
            }
        }

        Write-Host ""
    }
}

Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Generating HTML report..." -ForegroundColor cyan

# Генерируем HTML
$html = @"
<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="UTF-8">
<title>Статистика Pull Requests</title>
<style>
    body { font-family: Consolas, Monaco, monospace; font-size: 13px; margin: 20px; }
    table { border-collapse: collapse; width: 100%; }
    th, td { border: 1px solid #999; padding: 4px 8px; text-align: center; vertical-align: middle; white-space: nowrap; }
    th { background: #333; color: white; }
    td:first-child, th:first-child { text-align: left; background: #f0f0f0; font-weight: bold; position: sticky; left: 0; }
    .merged { background-color: #c8e6c9; }
    .closed { background-color: #ffcc80; }
    .open { background-color: #fff9c4; }
</style>
</head>
<body>
<h2>Статистика запросов на слияние для студентов из $studentDirsPath</h2>
<table>
<thead>
<tr>
<th>Репозиторий</th>
"@

# Собираем все уникальные номера PR
$sortedPRNumbers = $allPRNumbers | Sort-Object -Unique

# Заголовки столбцов
foreach ($num in $sortedPRNumbers) {
    $html += "<th>PR $num</th>"
}

$html += @"
</tr>
</thead>
<tbody>
"@

# Строки для каждого студента
foreach ($entry in $studentData) {
    $html += "<tr>"
    $html += "<td>$($entry.Repo)</td>"

    foreach ($num in $sortedPRNumbers) {
        $pr = $entry.AllPRs | Where-Object { $_.number -eq $num }

        if ($null -eq $pr) {
            $html += "<td></td>"
        }
        elseif ($pr.merged_at -ne $null) {
            $dateStr = $pr.created_at.ToString('dd.MM.yyyy')
            $branchStr = $pr.head.ref
            $html += "<td class='merged' title='$($pr.title)'>$dateStr<br>$branchStr</td>"
        }
        elseif ($pr.state -eq "closed") {
            $dateStr = $pr.created_at.ToString('dd.MM.yyyy')
            $branchStr = $pr.head.ref
            $html += "<td class='closed' title='$($pr.title)'>$dateStr<br>$branchStr</td>"
        }
        else {
            $dateStr = $pr.created_at.ToString('dd.MM.yyyy')
            $branchStr = $pr.head.ref
            $html += "<td class='open' title='$($pr.title)'>$dateStr<br>$branchStr</td>"
        }
    }

    $html += "</tr>"
}

$html += @"
</tbody>
</table>
</body>
</html>
"@

$htmlPath = Join-Path $PSScriptRoot "pr_report.html"
[System.IO.File]::WriteAllText($htmlPath, $html, [System.Text.Encoding]::UTF8)

Write-Host " Done. Report saved to: $htmlPath" -ForegroundColor green
Write-Host " Opening in browser..." -ForegroundColor cyan

# Открываем в браузере в фоне
Start-Process "xdg-open" $htmlPath

Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Done." -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
