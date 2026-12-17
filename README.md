# University IT Help Desk Ticket Management Database

**Individual Database Final Project | American University of Central Asia (AUCA)**

A PostgreSQL database for university IT support: students, faculty and staff report technical problems, technicians take and resolve the tickets, and every status change is kept in a history table. Each university computer has a permanent ID, so the IT department can see which machines keep having problems, even after they move to another room.

| | |
|---|---|
| **Author** | Khushvaqtsho Hukumatshoev (student ID 12723), hk12723@auca.kg |
| **Course** | Database, COM-213, Fall 2026 |
| **Database** | PostgreSQL 18 |
| **Tools** | pgAdmin 4, psql, Git, GitHub, draw.io, Python (Flask) for the demo app |

![Database ER Diagram](docs/er-diagram.png)

## At a glance

| What | Result |
|---|---|
| Tables | 7, in Third Normal Form ([normalization](docs/normalization.md)) |
| Rules enforced by the database | CHECK, UNIQUE, foreign keys, a partial unique index and 3 triggers |
| Validation tests | 16 integrity tests and 2 consistency checks, all passing ([validation.sql](tests/validation.sql)) |
| SQL reports | 8 basic and 6 advanced queries |
| Index test | 12.47 ms → 1.65 ms on 100,030 tickets ([indexing](docs/indexing.md)) |
| Backup and restore | `pg_dump` → `pg_restore` into a separate database, 16/16 tests pass on the copy ([backup](docs/backup-recovery.md)) |
| Security | SQL injection demo with two defenses, limited database role, bcrypt passwords in the demo app |
| Demo | Small local Flask app with login, requester and technician pages ([demo-app](demo-app/README.md)) |

## Contents

1. [Project Overview](#1-project-overview)
2. [Quick Start](#2-quick-start)
3. [Database Architecture](#3-database-architecture)
4. [Business Rules](#4-business-rules)
5. [Where Each Course Topic Is Used](#5-where-each-course-topic-is-used)
6. [Repository Structure](#6-repository-structure)
7. [SQL Reporting](#7-sql-reporting)
8. [Transactions and ACID](#8-transactions-and-acid)
9. [Indexing and Performance](#9-indexing-and-performance)
10. [Data Validation](#10-data-validation)
11. [Backup and Recovery](#11-backup-and-recovery)
12. [SQL Injection Demonstration](#12-sql-injection-demonstration)
13. [Local Demo Application](#13-local-demo-application)
14. [Current Limitations](#14-current-limitations)
15. [Future Improvements](#15-future-improvements)
16. [Academic Context](#16-academic-context)

Design documents: [requirements](docs/requirements.md) · [data dictionary](docs/data-dictionary.md) · [normalization](docs/normalization.md) · [indexing](docs/indexing.md) · [backup and recovery](docs/backup-recovery.md) · [SQL injection](docs/sql-injection.md)

## 1. Project Overview

This project designs and implements a relational database for managing IT support requests at a university.

The system stores technical problems reported by students, faculty, and staff, assigns IT technicians, tracks ticket progress, and preserves investigation comments and status history.

An additional feature is university computer tracking. Each computer has a permanent internal identifier, allowing the IT department to identify machines with recurring problems and support maintenance or replacement decisions. A ticket count alone is not proof of a hardware failure: the reports support human decisions, they do not recommend replacement automatically.

The project focuses on database architecture, data integrity, SQL reporting, transaction management, indexing, and backup and recovery. It is a database implementation, not a deployed web application.

### Project Objectives

- Design a relational database normalized to Third Normal Form (3NF).
- Establish primary keys, foreign keys, and integrity constraints.
- Manage support tickets, technicians, requesters, and categories.
- Track computer-related incidents and equipment retirement.
- Automatically record ticket status changes using PostgreSQL triggers.
- Generate useful SQL reports for IT support management.
- Demonstrate database transactions and ACID properties.
- Analyze query execution plans and indexing.
- Implement and test backup and recovery.
- Demonstrate an SQL injection attack and two defenses.
- Protect referenced data from deletion with `ON DELETE RESTRICT`.
- Export and import data using CSV files.
- Apply least privilege with a limited database role.
- Present the database through a small local demo application.

## 2. Quick Start

Requirements: PostgreSQL 18 and a PostgreSQL user that can create databases (for example `postgres`).

Run these commands in **PowerShell** from the repository folder:

```powershell
git clone https://github.com/hk12723/it-helpdesk-database.git
cd it-helpdesk-database

$psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe"
& $psql -h localhost -U postgres -c "CREATE DATABASE it_helpdesk;"
& $psql -h localhost -U postgres -d it_helpdesk -v ON_ERROR_STOP=1 -f sql/01_schema.sql
& $psql -h localhost -U postgres -d it_helpdesk -v ON_ERROR_STOP=1 -f sql/02_sample_data.sql
& $psql -h localhost -U postgres -d it_helpdesk -f tests/validation.sql
```

The last command should print `TEST 1 PASSED` to `TEST 16 PASSED`.

<details>
<summary>Using the PSQL Tool in pgAdmin instead</summary>

```sql
CREATE DATABASE it_helpdesk;
\c it_helpdesk
\set ON_ERROR_STOP on
\i 'C:/path/to/it-helpdesk-database/sql/01_schema.sql'
\i 'C:/path/to/it-helpdesk-database/sql/02_sample_data.sql'
\i 'C:/path/to/it-helpdesk-database/tests/validation.sql'
```

Replace the example path with the absolute path on your computer.

</details>

Then run the reports: `sql/03_basic_queries.sql`, `sql/04_advanced_queries.sql` and `sql/06_indexes.sql`. Run `sql/05_transactions.sql` separately to demonstrate transaction behavior.

**Important:**

- Do not rerun the schema or sample-data scripts against an already populated database.
- Scripts `07_status_triggers.sql` and `08_computer_retirement.sql` only upgrade an older database. Their definitions are already in `01_schema.sql`, so do not run them on a fresh installation.

### Sample data

The fictional dataset contains:

| Table | Records |
|---|---:|
| Requesters | 15 |
| Technicians | 4 |
| Categories | 5 |
| Computers | 10 |
| Tickets | 30 |
| Comments | 20 |
| Ticket status history | 56 |

The history records are generated automatically by the triggers.

## 3. Database Architecture

The database contains seven interconnected tables.

| Table | Description |
|---|---|
| `requesters` | Students, faculty, and staff who report problems |
| `technicians` | IT personnel responsible for support |
| `categories` | Classification of technical problems |
| `computers` | University computers and retirement information |
| `tickets` | Technical incidents, priorities, assignments, and statuses |
| `comments` | Technician investigation notes |
| `ticket_status_history` | Historical records of ticket status transitions |

### Relationships

| Relationship | Type |
|---|---|
| requester → tickets | one to many |
| category → tickets | one to many |
| technician → assigned tickets | one to many (a new ticket may be unassigned) |
| computer → tickets | one to many (a ticket may have no computer) |
| ticket → comments | one to many |
| technician → comments | one to many |
| ticket → status history | one to many |
| technician → status history (`changed_by`) | one to many |

The ER diagram at the top of this page shows all eight relationships in crow's-foot notation. The editable source is [docs/er-diagram.drawio](docs/er-diagram.drawio).

### Key design decisions

- **A computer's identity never changes.** `computer_id` is permanent; `computer_code` (such as `423-14`) is only the current room label and changes when the computer moves. Tickets reference `computer_id`, so a computer keeps its full ticket history after a move.
- **Two different locations.** `tickets.location_text` is where the problem was reported; `computers.location_text` is where the computer is now. Moving a computer does not rewrite old tickets.
- **Retire, do not delete.** A retired computer gets a `retired_at` time instead of being deleted. The unique index on `computer_code` covers only active computers, so a room code can be reused by a replacement computer, which gets a new `computer_id`.
- **One deliberate redundancy.** `room_code` repeats the room part of `computer_code` to make room queries simple; `chk_computer_code_room` stops the two values from disagreeing.
- **Current status and history are separate.** `tickets.status` holds the current status; `ticket_status_history` keeps every change. Triggers write the history in the same transaction as the status change, so they cannot disagree.
- **Nothing important is deleted.** All 8 foreign keys use `ON DELETE RESTRICT`, so a requester, technician, category or computer that still has tickets cannot be removed.
- **Requesters and technicians are separate tables.** This keeps the design simple for the course. A technician who reports a problem can also be stored as a requester.

## 4. Business Rules

### Ticket Management

Statuses: `Open → In Progress → Resolved`. Resolved tickets do not reopen; a recurring problem creates a new ticket.

Priorities: Low, Medium, High.

An Open ticket can remain unassigned. In Progress and Resolved tickets require an assigned technician. A Resolved ticket must have a resolution timestamp that is not earlier than its creation timestamp.

### Automatic Status History

When a ticket changes status, a trigger inserts a history record with the previous status, the new status, the assigned technician and the change time. The status change and its history record run in the same transaction, so one cannot be saved without the other.

Three triggers are installed on the `tickets` table: `trg_ticket_created`, `trg_ticket_status_changed` and `trg_validate_ticket_computer`.

### University Computer Tracking

Each computer has a permanent `computer_id` and a room-based `computer_code`, such as `423-01`. If a computer moves, its code changes but its ID stays the same, so its old tickets stay linked to it.

The database supports:

- Tracking multiple incidents involving one computer.
- Preventing two active computers from sharing the same code.
- Marking computers as retired.
- Retaining historical ticket references after retirement.
- Preventing new tickets from referencing retired computers.

### Rules and how they are enforced

| Rule | Enforced by | Test |
|---|---|---|
| Each requester email is unique | `UNIQUE` | 1 |
| Requester role is Student, Faculty or Staff | `chk_requester_role` | 2 |
| Priority is Low, Medium or High | `chk_ticket_priority` | 3 |
| A ticket belongs to an existing requester | foreign key | 4 |
| Resolved tickets have `resolved_at`, others do not | `chk_ticket_resolution` | 5 |
| Resolution time is not before creation time | `chk_resolution_time` | 6 |
| In Progress and Resolved tickets have a technician | `chk_ticket_assignment` | 7 |
| A ticket title is not blank | `chk_ticket_title` | 8 |
| A comment belongs to an existing ticket | foreign key | 9 |
| History uses only valid statuses | `chk_old_status`, `chk_new_status` | 10 |
| Only Open → In Progress → Resolved | trigger `trg_ticket_status_changed` | 11 |
| A new ticket starts as Open | trigger `trg_ticket_created` | 12 |
| No new tickets for a retired computer | trigger `trg_validate_ticket_computer` | 13 |
| Two active computers cannot share a code | partial unique index `uq_active_computer_code` | 14 |
| The computer code matches its room | `chk_computer_code_room` | 15 |
| Every status change gets exactly one history row | trigger `trg_ticket_status_changed` | 16 |

## 5. Where Each Course Topic Is Used

| Topic | In this project |
|---|---|
| Relational model and design | 7 tables, ER diagram, [requirements](docs/requirements.md), [data dictionary](docs/data-dictionary.md) |
| Normalization | 3NF explanation in [docs/normalization.md](docs/normalization.md) |
| Data types and constraints | `INTEGER`, `VARCHAR`, `TEXT`, `TIMESTAMPTZ`; `NOT NULL`, `UNIQUE`, `CHECK`, `DEFAULT` in `01_schema.sql` |
| Primary keys | `GENERATED ALWAYS AS IDENTITY` in every table |
| Foreign keys | 8 relationships with `ON DELETE RESTRICT` (`10_data_operations.sql`) |
| Insert, update, delete | `02_sample_data.sql`, `05_transactions.sql`, `10_data_operations.sql` |
| Filtering, sorting, searching | `03_basic_queries.sql` (`WHERE`, `ORDER BY`, `ILIKE`, date ranges) |
| Aggregates | `COUNT`, `AVG`, `GROUP BY`, `HAVING` in `03_basic_queries.sql` and `04_advanced_queries.sql` |
| Joins | multi-table `JOIN` and `LEFT JOIN` in `04_advanced_queries.sql` |
| Subqueries and CTEs | `WITH`, correlated `NOT EXISTS`, comparison with an average in `04_advanced_queries.sql` |
| Triggers | 3 triggers in `01_schema.sql` |
| Transactions and ACID | `BEGIN`, `COMMIT`, `ROLLBACK`, `SAVEPOINT`, `SELECT ... FOR UPDATE` in `05_transactions.sql` |
| Indexes and query plans | `06_indexes.sql`, `EXPLAIN (ANALYZE, BUFFERS)` on 100,030 tickets |
| Import and export | `\copy` to and from CSV in `11_import_export.sql` |
| Backup and recovery | `pg_dump` and `pg_restore` with verification |
| Users and permissions | limited role `demo_app` in `12_demo_app_role.sql` |
| Security | SQL injection demo in `09_sql_injection_demo.sql` |

## 6. Repository Structure

```text
it-helpdesk-database/
├── README.md
├── .gitignore
├── docs/
│   ├── requirements.md          Business rules
│   ├── data-dictionary.md       Tables, columns, types, constraints
│   ├── normalization.md         1NF to 3NF explanation
│   ├── er-diagram.drawio        Editable ER diagram
│   ├── er-diagram.png           Exported ER diagram
│   ├── indexing.md              Index test method and results
│   ├── backup-recovery.md       Backup, restore and verification
│   └── sql-injection.md         Injection attack and defenses
├── sql/
│   ├── 01_schema.sql            Tables, constraints, triggers
│   ├── 02_sample_data.sql       Fictional sample data
│   ├── 03_basic_queries.sql     Basic reports
│   ├── 04_advanced_queries.sql  Joins, CTEs, aggregation
│   ├── 05_transactions.sql      COMMIT, ROLLBACK, SAVEPOINT
│   ├── 06_indexes.sql           Indexes and EXPLAIN ANALYZE
│   ├── 07_status_triggers.sql   Upgrade script (not for fresh installs)
│   ├── 08_computer_retirement.sql  Upgrade script (not for fresh installs)
│   ├── 09_sql_injection_demo.sql   Runs only in it_helpdesk_injection
│   ├── 10_data_operations.sql   DELETE with ON DELETE RESTRICT
│   ├── 11_import_export.sql     CSV import and export
│   ├── 12_demo_app_role.sql     Limited role for the demo app
│   ├── 13_performance_data.sql  100,000 test tickets; runs only in it_helpdesk_perf
│   └── 14_demo_accounts.sql     Demo login accounts; runs only in it_helpdesk_demo
├── tests/
│   └── validation.sql           16 integrity tests and 2 consistency checks
├── evidence/                    Screenshots and outputs for each stage
├── exports/                     CSV files made by 11_import_export.sql (not in Git)
├── demo-app/                    Local Flask demo (not a production system)
└── oracle-certification/        Oracle certificate, learning history, training hours
```

## 7. SQL Reporting

### Basic Queries (`03_basic_queries.sql`)

1. All tickets, newest first.
2. Open tickets.
3. Unresolved High-priority tickets.
4. Tickets without an assigned technician.
5. Tickets created in a date range.
6. Search ticket titles.
7. Ticket count by status.
8. Average resolution time.

### Advanced Queries (`04_advanced_queries.sql`)

1. Ticket details with multiple joins.
2. Technician workload (CTE).
3. Categories with many unresolved tickets (`HAVING`).
4. Technicians without assigned tickets (correlated `NOT EXISTS`).
5. Requesters with more tickets than average (subquery).
6. Computers with repeated incidents, to support maintenance or replacement decisions.

## 8. Transactions and ACID

`sql/05_transactions.sql` demonstrates `BEGIN`, `COMMIT`, `ROLLBACK`, `SAVEPOINT` and row-level locking.

Ticket status changes and their automatic history entries are transactional: rolling back a status update also rolls back its history record.

The demonstrations show Atomicity and Consistency, while PostgreSQL's transaction isolation and write-ahead logging support Isolation and Durability.

## 9. Indexing and Performance

`sql/06_indexes.sql` adds indexes on commonly filtered `tickets` columns and compares query plans with `EXPLAIN (ANALYZE, BUFFERS)`.

The main test uses a separate database, `it_helpdesk_perf`, which contains the 30 sample tickets plus 100,000 synthetic tickets from `sql/13_performance_data.sql`. Only every 50th synthetic ticket is assigned, so one technician's tickets are a small part of the table.

```sql
SELECT * FROM tickets WHERE assigned_technician_id = 2;
```

| | Before index | After `idx_tickets_technician` |
|---|---|---|
| Plan | Seq Scan | Bitmap Index Scan + Bitmap Heap Scan |
| Rows returned | 507 of 100,030 | 507 of 100,030 |
| Rows read and discarded | 99,523 | 0 |
| Buffers (8 kB pages) | 1,641 | 503 |
| Execution time | 12.47 ms | 1.65 ms |

Screenshots of both query plans: [before](evidence/06-indexing/before.png) · [after](evidence/06-indexing/after.png).

In the 30-ticket `it_helpdesk` database the index gives no measurable benefit: all 30 rows fit on one table page, so PostgreSQL usually chooses a Seq Scan, because reading that one page is cheaper than reading the index first and then the table. The index is there for when the table grows.

Limitations: one run on one laptop, synthetic data, data already in memory. Only the technician index was measured. Indexes also make inserts and updates slightly slower.

Full method and results: [docs/indexing.md](docs/indexing.md). Raw output: [evidence/indexing_perf_output.txt](evidence/indexing_perf_output.txt).

## 10. Data Validation

`tests/validation.sql` runs 16 tests. Each test tries to break one rule and passes only if the database rejects it (see the table in [section 4](#rules-and-how-they-are-enforced)).

It also runs two consistency checks, including a check that each ticket's current status matches its latest status history entry. It ends with `ROLLBACK`, so the sample data is not changed.

![Validation results](evidence/03-clean-install/validation-16-tests-01.png)

### Delete Protection

`sql/10_data_operations.sql` shows that a row which other rows depend on cannot be deleted. For example, deleting a requester who still has tickets fails because the foreign key uses `ON DELETE RESTRICT`. This keeps ticket history complete: tickets never lose their requester.

## 11. Backup and Recovery

Backup with `pg_dump` in the custom archive format:

```powershell
pg_dump -h localhost -U postgres -d it_helpdesk -Fc -f it_helpdesk.backup
```

Restore into a **separate, empty** database, never over the original:

```powershell
pg_restore -h localhost -U postgres -d it_helpdesk_restore --no-owner --no-privileges --exit-on-error it_helpdesk.backup
```

Verification compares table counts, ticket and history records, constraints, indexes and representative query results. The 16 validation tests pass on the restored copy.

Backup archives and database credentials are never committed to GitHub (see `.gitignore`).

Full procedure and results: [docs/backup-recovery.md](docs/backup-recovery.md).

### CSV Export and Import

`sql/11_import_export.sql` exports a ticket status report to `exports/ticket_status_report.csv` with `\copy`, then imports the same file into the table `imported_status_report`. `\copy` runs on the client side, so it needs no superuser rights. The script uses a relative path, so run `psql` from the repository root folder.

## 12. SQL Injection Demonstration

The project demonstrates an SQL injection attack on a deliberately vulnerable search function and two defenses: a parameterized query and a limited database role. It runs only in a disposable test database, `it_helpdesk_injection`, never in `it_helpdesk`.

Run it after loading `sql/01_schema.sql` and `sql/02_sample_data.sql` into the test database:

```powershell
psql -h localhost -U postgres -d it_helpdesk_injection -f sql/09_sql_injection_demo.sql
```

The final `permission denied` error is expected. It shows the limited role blocking the attack.

Explanation, results and limits: [docs/sql-injection.md](docs/sql-injection.md).

## 13. Local Demo Application

The `demo-app/` folder contains a small Flask application that presents the database during the defense. Users log in with a demo account. Requesters create tickets and follow their own tickets. Technicians see all tickets, take and resolve them, add comments, and create tickets on behalf of a requester. Each ticket has a details page with its status history.

- It uses a separate database, `it_helpdesk_demo`, so the main `it_helpdesk` database is never changed by testing.
- It connects as the limited role `demo_app` (`sql/12_demo_app_role.sql`), not as `postgres`.
- Login accounts are in a demo-only table, `app_accounts` (`sql/14_demo_accounts.sql`). Passwords are stored as bcrypt hashes (pgcrypto), and the password check runs in SQL. The core schema in `01_schema.sql` does not change.
- All queries with user input use parameters, so the injection shown in section 12 is not possible through the app.
- Business rules are enforced by the database (constraints and triggers); the app only shows the result or the database error.

It is a local demonstration only. Setup, demo accounts and limitations: [demo-app/README.md](demo-app/README.md).

**The database rejects a backwards status change.** The app tries to move ticket 16 from In Progress back to Open; the trigger refuses, and the app only shows the database's message.

![Trigger rejects In Progress to Open](evidence/08-demo-app/trigger-rejects.png)

**Ticket details with the status history written by the triggers.**

![Ticket details](evidence/08-demo-app/ticket-details.png)

**Technician view: all tickets, with actions.**

![Technician page](evidence/08-demo-app/technician.png)

**Requester view: report a problem and follow your own tickets.**

![Requester page](evidence/08-demo-app/requester.png)

## 14. Current Limitations

This is a relational database project, not a production help desk application.

**Not included:**

- A production web or mobile interface. `demo-app/` is only a small local Flask demo.
- Real user authentication. The demo app uses demo accounts with public demo passwords, not university accounts. The main `it_helpdesk` database has no login accounts.
- Email or push notifications, file attachments, SLA monitoring.
- Multiple simultaneous technician assignments.
- Ticket reopening.

**Known design limits:**

- `changed_by` in the status history is the technician assigned at the time of the change, not an independently verified user.
- History rows can still be inserted manually by a user with INSERT rights on `ticket_status_history`.
- `chk_computer_code_room` compares only the text before the first `-` in `computer_code`.
- The database does not record who entered a ticket (a technician can create one on behalf of a requester), and reassignments are not recorded.
- The "my tickets" limit for requesters is enforced in the app, not in the database. Row-Level Security would be the database-level fix.

**Demo app limits:** public demo passwords, no HTTPS, no login lockout, no password reset, no CSRF tokens, and the `demo_app` role can read the password hashes. See [demo-app/README.md](demo-app/README.md).

The sample data is fictional and is intended for educational demonstration, not real university operations.

## 15. Future Improvements

- A production web interface for submitting and managing tickets.
- Sign-in with university accounts (single sign-on) instead of demo passwords.
- Row-Level Security, so the database itself limits each user to their own tickets.
- Technician dashboards and workload visualization.
- Automatic notifications.
- Additional equipment maintenance reports.
- SLA tracking and ticket escalation.

These extensions are outside the current academic project scope.

## 16. Academic Context

This is an individual academic database project developed for coursework at the American University of Central Asia. It is not an official AUCA system, and it does not use real university data.

**AI assistance:** I used an AI assistant (Claude) to explain concepts, review my design and code, and help with parts of the SQL, the demo app and the documentation. I ran and tested every script myself and can explain each part of the project.
