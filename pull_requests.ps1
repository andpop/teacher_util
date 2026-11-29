function Check-PullRequest {
    param (
        [string]$studentDir
    )
    Process {
        $studentRepo = $_.head.repo.clone_url
        $number = $_.number
        $title = $_.title
        $datePR = $_.created_at
        $branch = $task = $_.head.ref
        
        $checkScript = "check_$task.ps1"
        
        Write-Host "=====================================================" -ForegroundColor cyan 
        
        Write-Host $studentDir -ForegroundColor yellow 
        
        Push-Location $studentDir
        git pull teacher master
        git remote add student $studentRepo
        git fetch student
        git merge -m "Merge $task from student" student/$task
        Pop-Location

        if (-not (Test-Path $checkScript)) {
            Write-Host "Task from branch: $branch" -ForegroundColor yellow
            Write-Host "Creation date: $datePR" -ForegroundColor yellow
            Write-Host "Checking script $checkScript not found" -ForegroundColor red
            return
        }
        & .\$checkScript -studentDir $studentDir -task $task

        Write-Host $studentDir -ForegroundColor yellow
        Write-Host $title -ForegroundColor yellow
        Write-Host "Task from branch: $branch" -ForegroundColor yellow
        Write-Host "Creation date: $datePR" -ForegroundColor yellow

        Write-Host ""
        Write-Host "  1. Push without comments" -ForegroundColor darkGray
        Write-Host "  2. Skip without comments" -ForegroundColor darkGray
        Write-Host "  3. Add brief comment and push" -ForegroundColor darkGray
        Write-Host "  4. Add comment on GitHub" -ForegroundColor darkGray
        Write-Host ""

        do {
            $prompt = "Select action (1-4): "
            Write-Host $prompt -NoNewline -ForegroundColor cyan
            $choice = [Console]::ReadLine()
        } while ("1", "2", "3", "4" -notcontains $choice)

        Push-Location $studentDir

        if ($choice -eq "2") {
            # Skip — ничего не делаем
        }
        elseif ($choice -eq "3") {
            Write-Host ""
            Write-Host "  Brief comment: " -NoNewline -ForegroundColor yellow
            $comment = [Console]::ReadLine()

            # Сначала пушим
            git push teacher master

            # Затем добавляем комментарий к PR
            $prUrl = "https://api.github.com/repos/$($teacherRepo.Split('/')[-2])/$($teacherRepo.Split('/')[-1])/issues/$number/comments"
            $body = "Teacher comment: $comment"
            $payload = @{ body = $body } | ConvertTo-Json

            try {
                Invoke-RestMethod -Uri $prUrl -Headers $headers -Method Post -Body $payload -ContentType "application/json" | Out-Null
                Write-Host "  Comment posted to PR #$number" -ForegroundColor green
            }
            catch {
                Write-Host "  Failed to post comment: $_" -ForegroundColor red
            }
        }
        elseif ($choice -eq "4") {
            Write-Host ""
            Write-Host "  Comment on GitHub: " -NoNewline -ForegroundColor yellow
            $comment = [Console]::ReadLine()

            # Добавляем комментарий к PR
            $prUrl = "https://api.github.com/repos/$($teacherRepo.Split('/')[-2])/$($teacherRepo.Split('/')[-1])/issues/$number/comments"
            $body = "Teacher comment: $comment"
            $payload = @{ body = $body } | ConvertTo-Json

            try {
                Invoke-RestMethod -Uri $prUrl -Headers $headers -Method Post -Body $payload -ContentType "application/json" | Out-Null
                Write-Host "  Comment posted to PR #$number" -ForegroundColor green
            }
            catch {
                Write-Host "  Failed to post comment: $_" -ForegroundColor red
            }
        }
        else {
            # Push without comments (choice 1)
            git push teacher master
        }

        Pop-Location

    }
}

function Check-Student {
    param (
        [string]$studentName
    )
    Write-Host $studentName

    $studentRepo = "${teacherRepo}/${studentName}/pulls"
    $pullRequests = Invoke-RestMethod -Uri $studentRepo -Headers $headers

    if ($pullRequests.count -eq 0) { return }

    $pullRequests | Check-PullRequest -studentDir "${studentDirsPath}/${studentName}"

}

