# Teacher Utility — GIGACODE Context

## Directory Overview

This directory contains a set of **PowerShell scripts** (`.ps1`) used by an instructor to **automate checking of student lab submissions**. The primary use case is evaluating student work for a **Database course** (labs stored at `/home/andrey/labs/DB`).

The tooling fetches open pull requests from each student's GitHub repository, merges the task branch into the teacher's working copy, runs a task-specific check script, and optionally pushes the result back.

---

## Key Files

| File | Purpose |
|---|---|
| `main.ps1` | **Entry point.** Central launcher — prompts for action (check/statistics) and student directory. Executable on Linux (`chmod +x`). |
| `check_prs.ps1` | **Check runner.** Iterates over all student directories, fetches their PRs via the GitHub API, and launches the review pipeline. Accepts `-$studentDirsPath` parameter. |
| `pr_stat.ps1` | **Statistics utility.** Displays a table of all student PRs grouped by student, with active (open) and archived (merged) sections. Shows PR number, date, branch name, and title. Accepts `-$studentDirsPath` parameter. |
| `repo_stat.ps1` | **Repository tasks statistics.** Scans student repositories (branch `main`) for `task*.md` files via GitHub API and generates an HTML table showing which students have which task files. Accepts `-$studentDirsPath` parameter. |
| `pull_requests.ps1` | Defines `Check-PullRequest` and `Check-Student`. Fetches PRs from `api.github.com`, merges the student branch, invokes the matching `check_<Task>.ps1`, and prompts for approval to push results. |
| `checks_for_task.ps1` | Shared helper functions: `Write-DelimiterString`, `Check-Path` (verifies file existence, optionally prints content), `Check-Command` (runs a CLI command and reports success/failure). |
| `check_Task01.ps1` … `check_Task08.ps1` | Per-task check scripts. Each expects a `$studentDir` and `$task` parameter and validates that the required submission files exist (e.g. `genres.txt`, `movies.csv`, `ratings.csv`, `README.md`, `sqlite.txt`, etc.). |
| `config.json` | Configuration file with `baseStudentDir` and `teacherRepo`. |
| `token.txt` | GitHub API token (listed in `.gitignore`; used for authenticated API calls). |
| `log.txt` | Transcript log produced by `Start-Transcript` during `run_check.ps1` execution. |
| `.gitignore` | Ignores `token.txt` to prevent accidental credential leakage. |

---

## Architecture

```
main.ps1 (entry point)
    │
    ├─► check_prs.ps1  → pull_requests.ps1 → Check-Student → Check-PullRequest
    │                              │                   → Check-PullRequest
    │                                 │                       │
    │                                 │                       └─► git fetch + merge
    │                                 │                       └─► check_<Task>.ps1
    │                                 │                       └─► prompt → git push
    │                                 │
    │                                 └─► checks_for_task.ps1  → Check-Path, Check-Command
    │
    └─► pr_stat.ps1  → Generates HTML report + prints per-student PR statistics
    └─► repo_stat.ps1 → Generates HTML report + prints per-student task file stats
```

---

## How to Use

### Prerequisites

- **PowerShell 7+** (`pwsh`) — works on Linux and Windows.
- A valid GitHub personal access access token saved to `token.txt`.
- Student lab directories present at the path configured in `config.json` (`baseStudentDir`).
- Git remotes configured per student (a `teacher` remote pointing to the instructor's repo).

### Main Launcher (Recommended)

```powershell
pwsh ./main.ps1
```

Interactive menu:
1. Choose action: **"Check assignments"**, **"View PR statistics"**, **"View task statistics"**, or **"Quit"**
2. Choose student directory from `baseStudentDir`
3. After completing an action, returns to the main menu for another selection

### Running Checks Directly

```powershell
pwsh ./check_prs.ps1 -studentDirsPath "/home/andrey/labs"
```

This will:
1. Read the GitHub token from `token.txt`.
2. Iterate through each student directory.
3. Fetch open PRs from `${teacherRepo}/${studentName}/pulls`.
4. For each PR: merge the student branch, run `check_<Task>.ps1`, and prompt whether to push results.
5. Save all output to `log.txt`.

### Running PR Statistics

```powershell
pwsh ./pr_stat.ps1 -studentDirsPath "/home/andrey/labs"
```

Outputs per-student statistics grouped into two sections:
- **[Active]** — open PRs (green)
- **[Archived]** — merged PRs (gray)

For each PR: `#number`, `date`, `branch`, `title`.
Also generates an HTML report (`pr_report.html`) and opens it in the browser.

### Running Task Statistics

```powershell
pwsh ./repo_stat.ps1 -studentDirsPath "/home/andrey/labs"
```

Scans each student's repository (branch `main`) for `task*.md` files via GitHub API.
Generates an HTML report (`repo_task_report.html`) with a table showing which students have which task files.

### Running Checks for a Single Task

```powershell
pwsh ./check_Task01.ps1 -studentDir "/path/to/student" -task "Task01"
```

This validates that the student's submission folder contains all required files.

### PR Evaluation Menu

After checking each student PR, the teacher sees an interactive menu:

| # | Action | Description |
|---|---|---|
| 1 | **Push without comments** | Runs `git push teacher master` and proceeds to next PR |
| 2 | **Skip without comments** | Skips the PR, proceeds to next |
| 3 | **Add brief comment** | Prompts for comment → posts via GitHub Issues API → shows menu again |
| 4 | **Add comment on GitHub** | Opens PR page in browser (`xdg-open`) → shows menu again |
| 5 | **Open terminal at student dir** | Opens a terminal window (gnome-terminal → konsole → xterm) in the student's directory |
| 6 | **Quit check** | Aborts the entire check, returns to the main menu |

Items 3–5 show the menu again after execution.

---

## Submission Requirements (per task check)

Each `check_TaskXX.ps1` validates the following files in the student's task directory:

- `genres.txt`
- `movies.csv`
- `occupation.txt`
- `ratings.csv`
- `tags.csv`
- `users.txt`
- `ratings_count.txt` (content displayed)
- `README.md` (content displayed)
- `sqlite.txt` (content displayed)

---

## Configuration

| Variable | Location | Default | Description |
|---|---|---|---|
| `$baseStudentDir` | `config.json` | `/home/andrey/labs` | Root directory containing student folders |
| `$teacherRepo` | `config.json` | `https://api.github.com/repos/andpop-mrsu` | Base GitHub API URL |
| Token | `token.txt` | — | GitHub PAT for authenticated API access |

---

## Development Conventions

- **Language:** PowerShell (`.ps1`), compatible with PowerShell 7+ (`pwsh`).
- **Linux executable:** `main.ps1` has the executable bit set (`chmod +x`), can be invoked as `./main.ps1`.
- **Structure:** Functions are defined in module-style files and dot-sourced (`.`) by scripts that need them.
- **Error handling:** Minimal — uses `$?` and `-not ?` patterns for status checks.
- **Output:** Color-coded (`Write-Host` with `-ForegroundColor`) for visual distinction between success (green), errors (red), and informational messages (blue/cyan/yellow).
- **Logging:** `Start-Transcript` / `Stop-Transcript` in `check_prs.ps1` captures all output to `log.txt`.

---

## Notes

- This is a **teacher-side evaluation tool**, not a student-facing application.
- GitHub API calls use the older `Token` auth header format (`$headers.Add("Authorization", "Token $token")`). Consider migrating to `Bearer` if the token type changes.
- The merge strategy in `Check-PullRequest` uses a fixed merge message: `"Merge $task from student"`.
