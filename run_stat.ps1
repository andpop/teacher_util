#!pwsh
$studentDirsPath = "/home/andrey/labs/DB"
$teacherRepo = "https://api.github.com/repos/andpop-mrsu"

$headers = @{}
$token = ''
if (Test-Path ./token.txt) { $token = (Get-Content ./token.txt -Raw).Trim() }
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

# Собираем данные для HTML-таблицы
$studentData = @()
$studentDirs = Get-ChildItem $studentDirsPath -Attributes Directory

$allPRNumbers = @()

$studentDirs | ForEach-Object {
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
    $archivedPRs = $pullRequests | Where-Object { $_.state -eq "closed" -and $_.merged_at -ne $null }

    if ($activePRs.count -gt 0 -or $archivedPRs.count -gt 0) {
        Write-Host "--------------------------------------------------------" -ForegroundColor yellow
        Write-Host " Student: $studentName" -ForegroundColor yellow
        Write-Host "--------------------------------------------------------" -ForegroundColor yellow

        $allPRNumbers += $activePRs | ForEach-Object { $_.number }
        $allPRNumbers += $archivedPRs | ForEach-Object { $_.number }

        $sortedPRNumbers = $allPRNumbers | Sort-Object -Unique

        $row = [PSCustomObject]@{
            Repo       = $studentName
            ActivePRs  = $activePRs
            ArchivedPRs = $archivedPRs
            AllPRs     = $pullRequests | Sort-Object { $_.number }
        }
        $studentData += $row

        # Терминальный вывод
        $mergedList = $archivedPRs | ForEach-Object { "$($_.number)" }
        $openList = $activePRs | ForEach-Object { "$($_.number)" }

        Write-Host "  PRs: $($sortedPRNumbers -join ', ')" -ForegroundColor darkCyan

        if ($activePRs.count -gt 0) {
            Write-Host ""
            Write-Host "  [Active - $($( $activePRs ).count)] Open PRs" -ForegroundColor green
            Write-Host "  $('-' * 55)"
            foreach ($pr in $activePRs) {
                Write-Host "  #$($pr.number)  $($pr.created_at.ToString('dd.MM.yyyy'))  branch: $($pr.head.ref)  title: $($pr.title)" -ForegroundColor white
            }
        }

        if ($archivedPRs.count -gt 0) {
            Write-Host ""
            Write-Host "  [Archived - $($( $archivedPRs ).count)] Merged PRs" -ForegroundColor blue
            Write-Host "  $('-' * 55)"
            foreach ($pr in $archivedPRs) {
                Write-Host "  #$($pr.number)  $($pr.created_at.ToString('dd.MM.yyyy'))  branch: $($pr.head.ref)  title: $($pr.title)" -ForegroundColor darkGray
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
    .open { background-color: #fff9c4; }
</style>
</head>
<body>
<h2>Статистика Pull Requests — БД</h2>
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
