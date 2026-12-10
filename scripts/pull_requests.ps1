function Check-PullRequest {
    param (
        [string]$studentDir
    )
    Process {
        if ($script:CheckAborted) { return }

        $studentRepo = $_.head.repo.clone_url
        $number = $_.number
        $title = $_.title
        $datePR = $_.created_at
        $task = $_.head.ref
        $checkScript = "Checks/check_$task.ps1"
        $fullCheckScript = "${studentDirsPath}/Checks/check_$task.ps1"

        Write-Host "=====================================================" -ForegroundColor cyan

        Write-Host $studentDir -ForegroundColor yellow

        Push-Location $studentDir
        git pull teacher master
        git remote add student $studentRepo
        git fetch student
        git merge -m "Merge $task from student" student/$task
        Pop-Location

        if (-not (Test-Path $fullCheckScript)) {
            Write-Host "Task from branch: $task" -ForegroundColor yellow
            Write-Host "Creation date: $datePR" -ForegroundColor yellow
            Write-Host "Checking script $checkScript not found" -ForegroundColor red
            return
        }

        Write-Host "--------------------------------------------------" -ForegroundColor cyan
        Write-Host "Task:  $studentDir/$task" -ForegroundColor cyan
        Write-Host "--------------------------------------------------" -ForegroundColor cyan
        Write-Host "Check script: $fullCheckScript" -ForegroundColor cyan
        Write-Host ""

        & $fullCheckScript -studentDir $studentDir -task $task -checksHelpersPath "${PSScriptRoot}/checks_for_task.ps1"

        Write-Host $studentDir -ForegroundColor yellow
        Write-Host $title -ForegroundColor yellow
        Write-Host "Task from branch: $task" -ForegroundColor yellow
        Write-Host "Creation date: $datePR" -ForegroundColor yellow

        # URL для комментирования PR через GitHub API
        # base.repo.url — это API URL репозитория, нужно добавить /issues/{number}/comments
        $prApiUrl = "$($_.base.repo.url)/issues/$($_.number)/comments"

        # Основной цикл меню — повторяется после выбора 3 или 4
        while ($true) {
            Write-Host ""
            Write-Host "  1. Push without comments" -ForegroundColor darkGray
            Write-Host "  2. Skip without comments" -ForegroundColor darkGray
            Write-Host "  3. Add brief comment" -ForegroundColor darkGray
            Write-Host "  4. Add comment on GitHub" -ForegroundColor darkGray
            Write-Host "  5. Open terminal at student dir" -ForegroundColor darkGray
            Write-Host "  6. Quit check" -ForegroundColor red
            Write-Host ""

            do {
                $prompt = "Select action (1-6): "
                Write-Host $prompt -NoNewline -ForegroundColor cyan
                $choice = [Console]::ReadLine()
            } while ("1", "2", "3", "4", "5", "6" -notcontains $choice)

            if ($choice -eq "6") {
                # Прервать проверку
                $script:CheckAborted = $true
                Write-Host ""
                Write-Host "Check aborted by user." -ForegroundColor yellow
                return
            }
            elseif ($choice -eq "3") {
                # Добавляем комментарий через API
                $label = "Brief comment"
                Write-Host ""
                Write-Host "  ${label}: " -NoNewline -ForegroundColor yellow
                $comment = [Console]::ReadLine()

                # Добавляем комментарий к PR через GitHub API
                $body = "Teacher comment: $comment"
                $payload = @{ body = $body } | ConvertTo-Json

                try {
                    Invoke-RestMethod -Uri $prApiUrl -Headers $headers -Method Post -Body $payload -ContentType "application/json" | Out-Null
                    Write-Host "  Comment posted to PR #$number" -ForegroundColor green
                }
                catch {
                    Write-Host "  Failed to post comment: $_" -ForegroundColor red
                }

                # После комментария снова выводим меню
                continue
            }
            elseif ($choice -eq "4") {
                # Открываем страницу PR в браузере
                $htmlUrl = "$($_.base.repo.html_url)/pull/$number"
                Write-Host "  Open in browser: $htmlUrl" -ForegroundColor cyan
                & nohup xdg-open $htmlUrl >/dev/null 2>&1 &
                continue
            }
            elseif ($choice -eq "5") {
                # Открываем терминал в директории студента
                Write-Host "  Opening terminal at $studentDir" -ForegroundColor cyan
                if (Test-Path "/usr/bin/gnome-terminal") {
                    Start-Process gnome-terminal -ArgumentList "--working-directory=$studentDir" -NoNewWindow -Wait:$false
                }
                elseif (Test-Path "/usr/bin/konsole") {
                    Start-Process konsole -ArgumentList "--workdir=$studentDir" -NoNewWindow -Wait:$false
                }
                elseif (Test-Path "/usr/bin/xterm") {
                    Start-Process xterm -ArgumentList "-e", "cd '$studentDir'; exec bash" -NoNewWindow -Wait:$false
                }
                else {
                    # Фолбэк: xdg-open на директорию (открывает файловый менеджер)
                    Start-Process xdg-open -ArgumentList $studentDir -NoNewWindow -Wait:$false
                    Write-Host "  (terminal not found, opened file manager)" -ForegroundColor darkGray
                }
                continue
            }
            elseif ($choice -eq "1") {
                # Push without comments — просто пушим
                Push-Location $studentDir
                git push teacher master
                Pop-Location
                break
            }
            else {
                # Skip — ничего не делаем, выходим
                break
            }
        }

    }
}

function Check-Student {
    param (
        [string]$studentName
    )
    if ($script:CheckAborted) { return }

    Write-Host $studentName

    $studentRepo = "${teacherRepo}/${studentName}/pulls"
    $pullRequests = Invoke-RestMethod -Uri $studentRepo -Headers $headers

    if ($pullRequests.count -eq 0) { return }

    $pullRequests | Check-PullRequest -studentDir "${studentDirsPath}/${studentName}"

}

