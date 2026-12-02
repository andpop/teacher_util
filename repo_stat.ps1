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

# Получаем список студентов (исключаем Checks)
$students = Get-ChildItem $studentDirsPath -Attributes Directory | Where-Object { $_.Name -ne "Checks" }
if ($students.Count -eq 0) {
    Write-Host "No student directories found in $studentDirsPath" -ForegroundColor red
    exit 1
}

# Собираем данные для HTML-таблицы
$studentData = @()
$allTaskFiles = @{}  # хеш всех уникальных task файлов

# Первый проход: собираем все уникальные имена файлов task*.md
foreach ($student in $students) {
    $studentName = $student.Name
    $repoUrl = "${teacherRepo}/${studentName}"

    try {
        $repoInfo = Invoke-RestMethod -Uri "$repoUrl" -Headers $headers -ErrorAction Stop
        $branch = $repoInfo.default_branch
        $treeUrl = "${teacherRepo}/${studentName}/git/trees/${branch}?recursive=1"
        $tree = Invoke-RestMethod -Uri $treeUrl -Headers $headers -ErrorAction Stop
    }
    catch {
        continue
    }

    # Ищем .md файлы в корне репозитория (task*.md, регистр не важен)
    $taskFileObjects = $tree.tree | Where-Object { $_.path -cmatch '^[Tt]ask\d+\.md$' }
    $taskFileObjects = @($taskFileObjects)

    foreach ($tf in $taskFileObjects) {
        if ($tf.path -and $tf.path.Trim()) {
            if (-not $allTaskFiles.ContainsKey($tf.path)) {
                $allTaskFiles[$tf.path] = $true
            }
        }
    }
}

$sortedTaskFiles = @($allTaskFiles.Keys) | ForEach-Object {
    [PSCustomObject]@{
        path = $_
        sortNum = [int]($_ -replace '[Tt]ask(\d+)\.md', '$1')
    }
} | Sort-Object sortNum | ForEach-Object { $_.path }

if ($sortedTaskFiles.Count -eq 0) {
    Write-Host "No task files (task*.md) found in any student repo." -ForegroundColor yellow
    exit 0
}

# Второй проход: собираем данные по каждому студенту
foreach ($student in $students) {
    $studentName = $student.Name
    $repoUrl = "${teacherRepo}/${studentName}"

    try {
        $repoInfo = Invoke-RestMethod -Uri "$repoUrl" -Headers $headers -ErrorAction Stop
        $branch = $repoInfo.default_branch
        $treeUrl = "${teacherRepo}/${studentName}/git/trees/${branch}?recursive=1"
        $tree = Invoke-RestMethod -Uri $treeUrl -Headers $headers -ErrorAction Stop
    }
    catch {
        continue
    }

    $taskMap = @{}
    $taskFileObjects = $tree.tree | Where-Object { $_.path -cmatch '^[Tt]ask\d+\.md$' }
    $taskFileObjects = @($taskFileObjects)

    foreach ($tf in $taskFileObjects) {
        $taskMap[$tf.path] = @{ path = $tf.path }
    }

    if ($taskMap.Count -eq 0) { continue }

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
