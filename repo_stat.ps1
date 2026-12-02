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

    Write-Host "  [DEBUG] Processing student: ${studentName}" -ForegroundColor magenta
    Write-Host "  [DEBUG] Repo URL: ${repoUrl}" -ForegroundColor magenta

    try {
        $repoInfo = Invoke-RestMethod -Uri "$repoUrl" -Headers $headers -ErrorAction Stop
        $fullName = $repoInfo.full_name
        $branch = $repoInfo.default_branch

        Write-Host "  [DEBUG] fullName: ${fullName}, branch: ${branch}" -ForegroundColor magenta

        # Используем тот же формат URL, что и в pr_stat.ps1
        $treeUrl = "${teacherRepo}/${studentName}/git/trees/${branch}?recursive=1"
        Write-Host "  [DEBUG] Tree URL: ${treeUrl}" -ForegroundColor magenta
        $tree = Invoke-RestMethod -Uri $treeUrl -Headers $headers -ErrorAction Stop
    }
    catch {
        Write-Host "  [DEBUG] Failed for ${studentName}: $_" -ForegroundColor magenta
        continue
    }

    # Ищем файлы task*.md (.md файлы внутри директорий Task\d+)
    $taskFiles = @()
    if ($tree.tree) {
        # Дебаг: вывести первые 10 файлов из tree
        Write-Host "  [DEBUG] Tree contains $($tree.tree.Count) items" -ForegroundColor magenta
        $sampleFiles = $tree.tree | Select-Object -First 10 | ForEach-Object { $_.path }
        Write-Host "  [DEBUG] Sample files: $($sampleFiles -join ', ')" -ForegroundColor magenta

        # Ищем .md файлы в корне репозитория (Task*.md, регистр не важен)
        $taskFileObjects = $tree.tree | Where-Object { $_.path -cmatch '^[Tt]ask\d+\.md$' }
        $taskFiles = @()
        foreach ($tf in $taskFileObjects) {
            $taskFiles += $tf.path
        }
    }

    # Собираем все уникальные имена файлов (даже если task файлов нет — логируем)
    foreach ($tf in $taskFiles) {
        if ($tf -and $tf.Trim()) {
            if (-not $allTaskFiles.ContainsKey($tf)) {
                $allTaskFiles[$tf] = $true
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
Write-Host "DEBUG: allTaskFiles count: $($allTaskFiles.Count)" -ForegroundColor magenta
Write-Host "DEBUG: sortedTaskFiles count: $($sortedTaskFiles.Count)" -ForegroundColor magenta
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
        $fullName = $repoInfo.full_name
        $branch = $repoInfo.default_branch

        $treeUrl = "${teacherRepo}/${fullName}/git/trees/${branch}?recursive=1"
        $tree = Invoke-RestMethod -Uri $treeUrl -Headers $headers -ErrorAction Stop
    }
    catch {
        Write-Host "  [DEBUG] Failed for ${studentName}: $_" -ForegroundColor magenta
        continue
    }

    $taskMap = @{}
    if ($tree.tree) {
        $taskFileObjects = $tree.tree | Where-Object { $_.path -cmatch '^[Tt]ask\d+\.md$' }
        Write-Host "  Found $($taskFileObjects.Count) task files for ${studentName}" -ForegroundColor magenta
        foreach ($tf in $taskFileObjects) {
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
