#!pwsh
param(
    [string]$studentDirsPath = ""
)

if (-not $studentDirsPath) {
    Write-Host "Usage: pwsh ./repo_stat.ps1 -studentDirsPath </path/to/student/dirs>" -ForegroundColor red
    exit 1
}

if (-not (Test-Path $studentDirsPath)) {
    Write-Host "Directory not found: $studentDirsPath" -ForegroundColor red
    exit 1
}

# Загружаем конфигурацию
$configPath = Join-Path $PSScriptRoot "config.json"
if (-not (Test-Path $configPath)) {
    Write-Host "Config file not found: $configPath" -ForegroundColor red
    exit 1
}

$config = Get-Content $configPath -Raw | ConvertFrom-Json
$teacherRepo = $config.teacherRepo

$headers = @{}
$token = ''
if (Test-Path (Join-Path $PSScriptRoot "token.txt")) {
    $token = (Get-Content (Join-Path $PSScriptRoot "token.txt") -Raw).Trim()
}
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "          Repository Tasks Statistics" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

# Получаем список студентов
$students = Get-ChildItem $studentDirsPath -Attributes Directory
if ($students.Count -eq 0) {
    Write-Host "No student directories found in $studentDirsPath" -ForegroundColor red
    exit 1
}

# Собираем данные для HTML-таблицы
$studentData = @()
$allTaskFiles = @{}  # хеш всех уникальных task файлов

# Сначала собираем все уникальные имена файлов task*.md
$students | ForEach-Object {
    $studentName = $_.Name
    # Получаем информацию о репозитории через API
    $repoUrl = "${teacherRepo}/${studentName}"

    try {
        $repoInfo = Invoke-RestMethod -Uri "$repoUrl" -Headers $headers -ErrorAction Stop
        $apiUrl = $repoInfo.html_url -replace '^https?://', 'https://api.github.com/repos/'
        $branch = "master"
        if ($repoInfo.default_branch) { $branch = $repoInfo.default_branch }

        $treeUrl = "$apiUrl/git/trees/$branch?recursive=1"
        $tree = Invoke-RestMethod -Uri $treeUrl -Headers $headers -ErrorAction Stop
    }
    catch {
        return
    }

    # Ищем файлы task*.md
    $taskFiles = @()
    if ($tree.tree) {
        $taskFiles = $tree.tree | Where-Object { $_.path -match '^task\d+\.md$' } | Sort-Object { [int]($_.path -replace 'task(\d+)\.md', '$1') }
    }

    if ($taskFiles.Count -eq 0) { return }

    # Собираем все уникальные имена файлов
    foreach ($tf in $taskFiles) {
        if (-not $allTaskFiles.ContainsKey($tf.path)) {
            $allTaskFiles[$tf.path] = $true
        }
    }
}

$sortedTaskFiles = @($allTaskFiles.Keys) | Sort-Object { [int]($_ -replace 'task(\d+)\.md', '$1') }
if ($sortedTaskFiles.Count -eq 0) {
    Write-Host "No task files (task*.md) found in any student repo." -ForegroundColor yellow
    exit 0
}

# Второй проход: собираем данные по каждому студенту
$students | ForEach-Object {
    $studentName = $_.Name
    $repoUrl = "${teacherRepo}/${studentName}"

    try {
        $repoInfo = Invoke-RestMethod -Uri "$repoUrl" -Headers $headers -ErrorAction Stop
        $apiUrl = $repoInfo.html_url -replace '^https?://', 'https://api.github.com/repos/'
        $branch = "master"
        if ($repoInfo.default_branch) { $branch = $repoInfo.default_branch }

        $treeUrl = "$apiUrl/git/trees/$branch?recursive=1"
        $tree = Invoke-RestMethod -Uri $treeUrl -Headers $headers -ErrorAction Stop
    }
    catch {
        return
    }

    $taskMap = @{}
    if ($tree.tree) {
        $taskFiles = $tree.tree | Where-Object { $_.path -match '^task\d+\.md$' }
        foreach ($tf in $taskFiles) {
            $taskMap[$tf.path] = @{
                path = $tf.path
            }
        }
    }

    if ($taskMap.Count -eq 0) { return }

    $row = [PSCustomObject]@{
        Repo      = $studentName
        TaskFiles = $taskMap
    }
    $studentData += $row

    # Консольный вывод
    Write-Host "--------------------------------------------------------" -ForegroundColor yellow
    Write-Host " Student: $studentName" -ForegroundColor yellow
    Write-Host "--------------------------------------------------------" -ForegroundColor yellow
    foreach ($tf in $sortedTaskFiles) {
        if ($taskMap.ContainsKey($tf)) {
            Write-Host "  [OK] $tf" -ForegroundColor green
        }
        else {
            Write-Host "  [--] $tf" -ForegroundColor darkGray
        }
    }
    Write-Host ""
}

if ($studentData.Count -eq 0) {
    Write-Host "No task files (task*.md) found in any student repo." -ForegroundColor yellow
    exit 0
}

Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Generating HTML report..." -ForegroundColor cyan

# Генерируем HTML
$cssStyle = @'
    body { font-family: Consolas, Monaco, monospace; font-size: 13px; margin: 20px; }
    table { border-collapse: collapse; width: 100%; }
    th, td { border: 1px solid #999; padding: 4px 8px; text-align: center; vertical-align: middle; white-space: nowrap; }
    th { background: #333; color: white; }
    td:first-child, th:first-child { text-align: left; background: #f0f0f0; font-weight: bold; position: sticky; left: 0; }
    .present { background-color: #c8e6c9; }
    .missing { background-color: #ffcdd2; }
'@

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Repository Tasks Statistics</title>
<style>
$cssStyle
</style>
</head>
<body>
<h2>Task files (task*.md) statistics for students from $studentDirsPath</h2>
<table>
<thead>
<tr>
<th>Repository</th>
"@

foreach ($tf in $sortedTaskFiles) {
    $html += "<th>$tf</th>"
}

$html += @"
</tr>
</thead>
<tbody>
"@

foreach ($entry in $studentData) {
    $html += "<tr>"
    $html += "<td>$($entry.Repo)</td>"

    foreach ($tf in $sortedTaskFiles) {
        if ($entry.TaskFiles.ContainsKey($tf)) {
            # Собираем raw URL
            $repoName = $entry.Repo
            $html += "<td class='present'><a href='$teacherRepo/$repoName/blob/master/$tf' target='_blank'>$tf</a></td>"
        }
        else {
            $html += "<td class='missing'>--</td>"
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

$htmlPath = Join-Path $PSScriptRoot "repo_task_report.html"
[System.IO.File]::WriteAllText($htmlPath, $html, [System.Text.Encoding]::UTF8)

Write-Host " Done. Report saved to: $htmlPath" -ForegroundColor green
Write-Host " Opening in browser..." -ForegroundColor cyan

# Открываем отчёт в браузере
& nohup xdg-open $htmlPath >/dev/null 2>&1 &

Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Done." -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
