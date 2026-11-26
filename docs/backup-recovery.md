# Backup and Recovery

This document describes how the `it_helpdesk` database was backed up and restored,
and what was checked afterwards. All commands were run on a local Windows computer
with PostgreSQL 18. All data is fictional.

## 1. Backup method

The backup was made with `pg_dump` in **custom format** (`-Fc`). This format is
compressed and can be restored with `pg_restore`.

Command (PowerShell, not PSQL):

```powershell
& "C:\Program Files\PostgreSQL\18\bin\pg_dump.exe" -h localhost -p 5432 -U postgres -d it_helpdesk -Fc -f "$HOME\Documents\PostgreSQL_Backups\it_helpdesk_final.backup"
```

- Date of backup: 2026-11-21.
- Result: exit code `0`, file size 27,102 bytes.
- The backup file is stored **outside the Git repository**, and `.gitignore`
  ignores backup files, so a database copy is not published to GitHub.
- The password is typed at the prompt. No password is stored in any project file.

## 2. Checking the backup file

```powershell
& "C:\Program Files\PostgreSQL\18\bin\pg_restore.exe" -l "$HOME\Documents\PostgreSQL_Backups\it_helpdesk_final.backup"
```

`-l` only lists the contents and does not change any database. The list showed:

- 7 tables and 7 `TABLE DATA` entries (the rows are in the file)
- 2 functions: `record_ticket_status_history` and `validate_ticket_computer`
- 3 triggers: `trg_ticket_created`, `trg_ticket_status_changed`,
  `trg_validate_ticket_computer`
- 5 indexes, including `uq_active_computer_code`
- 8 foreign keys, primary keys and unique keys
- 7 `SEQUENCE SET` entries, so the identity counters are saved

CHECK constraints are part of each table definition, so they are not listed
separately. They were checked after the restore (section 4).

## 3. Restore

The backup was restored into a **new, empty database**. The original database
was never overwritten.

```powershell
& "C:\Program Files\PostgreSQL\18\bin\createdb.exe" -h localhost -p 5432 -U postgres it_helpdesk_final_restore

& "C:\Program Files\PostgreSQL\18\bin\pg_restore.exe" -h localhost -p 5432 -U postgres -d it_helpdesk_final_restore --no-owner --no-privileges --exit-on-error "$HOME\Documents\PostgreSQL_Backups\it_helpdesk_final.backup"
```

- `--exit-on-error` stops at the first error, so a half-restored database
  is not reported as a success.
- `--no-owner` and `--no-privileges` avoid depending on the original owner
  and permissions.
- Result: exit code `0`.

## 4. Verification of the restored database

Checked in `it_helpdesk_final_restore` with the PSQL Tool in pgAdmin 4:

| Check | Expected | Result |
|---|---|---|
| Connected database (`\conninfo`) | `it_helpdesk_final_restore` | Verified |
| Row counts: requesters, technicians, categories, computers, tickets, comments, ticket_status_history | 15 / 4 / 5 / 10 / 30 / 20 / 57 | Identical to the original |
| `\d computers` | `chk_computer_code_room` and `uq_active_computer_code` present | Verified |
| `tests/validation.sql` (16 tests) | 16 PASSED, CHECK A and CHECK B return 0 rows, ends with ROLLBACK | Verified |

The validation script changes nothing permanently, because it ends with `ROLLBACK`.
Passing it on the restored copy shows that constraints, triggers and foreign keys
work after the restore, not only that the rows exist.

## 5. Before the final backup

The original database had an extra duplicate index, `usq_active_computer_code`,
with the same definition as `uq_active_computer_code`. It was removed with
`DROP INDEX usq_active_computer_code;` before the final backup, so the backup
matches `sql/01_schema.sql`.

## 6. Limits

- The backup and the restore were done on the same computer. This shows the
  backup file is usable, but it does not protect against losing that computer.
  A real system needs a copy on another device or location.
- The backup was made by hand. It is not scheduled.
- The restore was not tested on another computer or another PostgreSQL version.
- A backup file contains all the data. A real system with real personal data
  would need access control and encryption for the file.

## 7. Evidence

Screenshots are in `evidence/07-backup-restore/`:

- `restore-conninfo.png`: connection to `it_helpdesk_final_restore`
- `restore-validation-01.png`: validation tests 1-11
- `restore-validation-02.png`: validation tests 6-16, both checks, ROLLBACK