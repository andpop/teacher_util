#!pwsh
$studentDirsPath = "/home/andrey/labs/DB"
$teacherRepo = "https://api.github.com/repos/andpop-mrsu"

$headers = @{}
$token = ''
if (Test-Path ./token.txt) { $token = (Get-Content ./token.txt -Raw).Trim() }
$headers.Add("Authorization", "Token $token")
$headers.Add("Accept", "application/vnd.github.v3+json")

Write-Host ""
Write-Host "========================================================" -ForegroundColor cyan
Write-Host "           Student Pull Requests Statistics" -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
Write-Host ""

$studentDirs = Get-ChildItem $studentDirsPath -Attributes Directory

$studentDirs | ForEach-Object {
    $studentName = $_.Name
    $studentRepo = "${teacherRepo}/${studentName}/pulls?state=all"

    try {
        $pullRequests = Invoke-RestMethod -Uri $studentRepo -Headers $headers -ErrorAction Stop
    }
    catch {
        Write-Host "[$studentName] Failed to fetch PRs: $_" -ForegroundColor darkYellow
        Write-Host ""
        return
    }

    if ($pullRequests.count -eq 0) { return }

    $activePRs = $pullRequests | Where-Object { $_.state -eq "open" }
    $archivedPRs = $pullRequests | Where-Object { $_.state -eq "closed" -and $_.merged_at -ne $null }

    if ($activePRs.count -gt 0 -or $archivedPRs.count -gt 0) {
        Write-Host "--------------------------------------------------------" -ForegroundColor yellow
        Write-Host " Student: $studentName" -ForegroundColor yellow
        Write-Host "--------------------------------------------------------" -ForegroundColor yellow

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
Write-Host " Done." -ForegroundColor cyan
Write-Host "========================================================" -ForegroundColor cyan
