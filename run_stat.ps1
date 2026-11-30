#!pwsh
param(
    [string]$studentDirsPath = ""
)

if (-not $studentDirsPath) {
    Write-Host "Usage: pwsh ./run_stat.ps1 -studentDirsPath </path/to/student/dirs>" -ForegroundColor red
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
Write-Host "           Student Pull Requests Statistics" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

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
    .open { background-color: #ffff00; }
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

# Открываем отчёт в браузере — кроссплатформенно
function Open-FileInBrowser {
    param([string]$FilePath)

    if ($env:WSL_DISTRO_NAME) {
        # === WSL ===
        # В WSL без Desktop Environment нет подходящего способа открыть браузер автоматически.
        # Показываем путь и Windows-путь для ручного открытия.

        # wslview — новый способ подключения к Windows (WSL 2, ubuntu 24.04+)
        if (Get-Command wslview -ErrorAction SilentlyContinue) {
            wslview "$FilePath" 2>$null
            return
        }

        # Пробуем браузеры из WSL (firefox, edge и т.д.)
        $wslBrowsers = @("firefox", "microsoft-edge", "google-chrome", "google-chrome-stable", "chromium", "chromium-browser")
        foreach ($browser in $wslBrowsers) {
            if (Get-Command $browser -ErrorAction SilentlyContinue) {
                try {
                    & $browser "$FilePath" 2>$null
                    return
                }
                catch { continue }
            }
        }

        # Fallback — показываем путь и Windows-путь
        $winPath = ""
        if (Get-Command wslpath -ErrorAction SilentlyContinue) {
            $winPath = wslpath -w "$FilePath"
        }

        Write-Host "" -ForegroundColor yellow
        Write-Host "========================================================" -ForegroundColor yellow
        Write-Host " Report saved to:" -ForegroundColor yellow
        Write-Host "   $htmlPath" -ForegroundColor cyan
        if ($winPath) {
            Write-Host "   $winPath" -ForegroundColor cyan
        }
        Write-Host "========================================================" -ForegroundColor yellow
        Write-Host ""
        return
    }
    else {
        # === Нативный Linux ===
        if (Get-Command xdg-open -ErrorAction SilentlyContinue) {
            Start-Process xdg-open -ArgumentList $FilePath -NoNewWindow -Wait:$false
            return
        }

        # Нативный Linux fallback
        $browsers = @("firefox", "microsoft-edge", "google-chrome", "chromium-browser")
        foreach ($browser in $browsers) {
            if (Get-Command $browser -ErrorAction SilentlyContinue) {
                try {
                    Start-Process $browser -ArgumentList $FilePath -NoNewWindow -Wait:$false -ErrorAction Stop
                    return
                }
                catch { continue }
            }
        }
    }

    # === Нативный Windows ===
    if ($IsWindows -or (Get-Command Invoke-Item -ErrorAction SilentlyContinue)) {
        Invoke-Item $FilePath
        return
    }

    # === Fallback ===
    Write-Host " Report saved to: $htmlPath" -ForegroundColor yellow
}

Open-FileInBrowser -FilePath $htmlPath

Write-Host "========================================================" -ForegroundColor cyan
Write-Host " Done." -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
