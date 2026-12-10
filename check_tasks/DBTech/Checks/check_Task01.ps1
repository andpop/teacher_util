param(
    [string]$studentDir,
    [string]$task,
    [string]$checksHelpersPath
)

function Check-Task {
    Write-Host "--------------------------------------------------" -ForegroundColor blue
    Write-Host "Task: ", (Get-Location).Path -ForegroundColor blue

    $doneChecks = $failureChecks = 0

    if (Check-Path -Path genres.txt) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path movies.csv) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path occupation.txt) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path ratings.csv) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path tags.csv) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path users.txt) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path ratings_count.txt -ShowContent) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path README.md -ShowContent) { $doneChecks++ } else { $failureChecks++ }
    if (Check-Path -Path sqlite.txt -ShowContent) { $doneChecks++ } else { $failureChecks++ }

    Write-DelimiterString
    Write-Host "Total ok: $doneChecks" -ForegroundColor green
    Write-Host "Total error: $failureChecks" -ForegroundColor red
}


. $checksHelpersPath

$taskDir = "$studentDir/$task"

if (-not (Test-Path $taskDir)) {
    Write-Host "There are no folder $taskDir" -ForegroundColor red
    return
}

Push-Location "$taskDir"
Check-Task
Pop-Location
    
Write-Host "--------------------------------------------------" -ForegroundColor blue

