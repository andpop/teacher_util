# Prepare Scripts

Scripts for preparing student infrastructure: GitHub repositories and local directories.

## prepare_names.ps1

Generates student names with prefix from `students.txt`.

### Usage

```powershell
pwsh ./prepare_scripts/prepare_names.ps1
```

### Requirements

- File `students.txt` must exist in this directory
- Format: `Фамилия_ИО` (Russian last name + initials)

### Example `students.txt`:

```
Иванов_АВ
Петров_ГС
Сидоров_ЕК
```

### Output

`names_with_prefix.txt` — one generated name per line:

```
304_DB_IVANOV_AV
304_DB_PETROV_GS
304_DB_SIDOROV_EK
```

### Steps

1. Run `prepare_names.ps1`
2. Enter repository prefix (e.g. `304_DB`)
3. Script reads `students.txt`, transliterates, and writes `names_with_prefix.txt`
