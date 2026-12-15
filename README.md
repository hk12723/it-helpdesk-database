# University IT Help Desk Ticket Management Database

**Individual Database Final Project | American University of Central Asia (AUCA)**

**Author:** Khushvaqtsho Hukumatshoev (student ID 12723)\
**Email:** hk12723@auca.kg\
**Course:** Database, COM-213, Fall 2026\
**Database:** PostgreSQL 18\
**Tools:** PostgreSQL, pgAdmin 4, SQL, Git, GitHub, Python (Flask) for the demo app

## 1. Project Overview

This project designs and implements a relational database for managing IT support requests at a university.

The system stores technical problems reported by students, faculty, and staff, assigns IT technicians, tracks ticket progress, and preserves investigation comments and status history.

An additional feature is university computer tracking. Each computer has a permanent internal identifier, allowing the IT department to identify machines with recurring problems and support maintenance or replacement decisions.

The project focuses on database architecture, data integrity, SQL reporting, transaction management, indexing, and backup and recovery.

It is a database implementation, not a deployed web application.

## 2. Project Objectives

The main objectives are to:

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
- - Protect referenced data from deletion with `ON DELETE RESTRICT`.
- Export and import data using CSV files.
- Apply least privilege with a limited database role.
- Present the database through a small local demo application.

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

- One requester can submit multiple tickets.
- One technician can be assigned multiple tickets.
- One category can contain multiple tickets.
- One computer can be associated with multiple tickets.
- One ticket can have multiple comments.
- One ticket can have multiple status-history records.

A ticket can exist without an assigned technician or a computer reference, depending on the nature and stage of the problem.

### ER Diagram

![Database ER Diagram](docs/er-diagram.png)

Additional design documentation:

- [Business requirements](docs/requirements.md)
- [Data dictionary](docs/data-dictionary.md)
- [Normalization](docs/normalization.md)

## 4. Business Rules

### Ticket Management

The supported ticket statuses are:

`Open → In Progress → Resolved`

Tickets have three priority levels: Low, Medium, and High.

An Open ticket can initially remain unassigned. In Progress and Resolved tickets require an assigned technician.

A Resolved ticket must contain a resolution timestamp that is not earlier than its creation timestamp.

PostgreSQL constraints enforce valid statuses, priorities, references, and timestamps.

### Automatic Status History

The database uses PostgreSQL triggers to record ticket creation and valid status transitions.

When a ticket changes status, the database automatically inserts a history record containing the previous status, new status, assigned technician, and change timestamp.

Status changes and their history records execute within the same transaction.

Three triggers are installed on the tickets table: trg_ticket_created, trg_ticket_status_changed, and trg_validate_ticket_computer.

### University Computer Tracking

Each computer has a permanent `computer_id` and a room-based `computer_code`, such as `423-01`.

The database supports:

- Tracking multiple incidents involving one computer.
- Preventing two active computers from sharing the same code.
- Marking computers as retired.
- Retaining historical ticket references after retirement.
- Preventing new tickets from referencing retired computers.

This supports reports identifying computers that repeatedly require maintenance.

## 5. Repository Structure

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
├── exports/                     CSV files produced by 11_import_export.sql
├── demo-app/                    Local Flask demo (not a production system)
└── oracle-certification/        Oracle certificate, learning history, training hours
```

Scripts 07 and 08 upgrade an older database. Their definitions are already
in `01_schema.sql`, so do not run them on a fresh installation.

## 6. Installation and Setup

### Prerequisites

- PostgreSQL 18
- pgAdmin 4 or a compatible PostgreSQL client
- Access to a PostgreSQL user with database creation privileges

### Step 1 — Clone the repository

```bash
git clone https://github.com/hk12723/it-helpdesk-database.git
cd it-helpdesk-database
```

### Step 2 — Create a database

In the PostgreSQL PSQL Tool, connect to the default database and execute:

```sql
CREATE DATABASE it_helpdesk;
```

Then connect:

```sql
\c it_helpdesk
```

### Step 3 — Create the database schema

From the PSQL Tool, execute:

```sql
\set ON_ERROR_STOP on
\i 'C:/path/to/it-helpdesk-database/sql/01_schema.sql'
```

Replace the example path with the absolute path on your computer.

This script creates the seven tables, their constraints, and the trigger definitions.

### Step 4 — Insert sample data

```sql
\i 'C:/path/to/it-helpdesk-database/sql/02_sample_data.sql'
```

The fictional dataset is designed to include:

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

Do not rerun the schema or sample-data scripts against an already populated database.

### Step 5 — Run reports and tests

Execute the following files:

```sql
\i 'C:/path/to/it-helpdesk-database/sql/03_basic_queries.sql'
\i 'C:/path/to/it-helpdesk-database/sql/04_advanced_queries.sql'
\i 'C:/path/to/it-helpdesk-database/sql/06_indexes.sql'
\i 'C:/path/to/it-helpdesk-database/tests/validation.sql'
```

Use `05_transactions.sql` separately to demonstrate transaction behavior.

Do not execute `07_status_triggers.sql` or `08_computer_retirement.sql` during a fresh installation if their definitions already exist in `01_schema.sql`.

## 7. SQL Reporting

### Basic Queries

The project includes queries for:

- Viewing tickets in chronological order.
- Finding Open tickets.
- Identifying unresolved High-priority tickets.
- Finding tickets without assigned technicians.
- Filtering tickets by creation date.
- Searching ticket titles.
- Counting tickets by status.
- Calculating average resolution time.

### Advanced Queries

Advanced SQL reports use joins, aggregation, subqueries, common table expressions (CTEs), and `HAVING`.

Reports include technician workload, frequent incident categories, requester activity, and computers with repeated problems.

One important report counts incidents per computer to help identify equipment requiring maintenance or replacement.

## 8. Transactions and ACID

The project demonstrates PostgreSQL transactions using:

- `BEGIN`
- `COMMIT`
- `ROLLBACK`
- `SAVEPOINT`
- Row-level locking

Ticket status changes and their automatic history entries are transactional. Rolling back a ticket status update also rolls back its corresponding history record.

The transaction demonstrations illustrate Atomicity and Consistency, while PostgreSQL's transaction isolation and write-ahead logging support Isolation and Durability.

See `sql/05_transactions.sql`.

## 9. Indexing and Performance

`sql/06_indexes.sql` adds indexes on commonly filtered `tickets` columns and
compares query plans with `EXPLAIN (ANALYZE, BUFFERS)`.

The main test uses a separate database, `it_helpdesk_perf`, which contains the
30 sample tickets plus 100,000 synthetic tickets from
`sql/13_performance_data.sql`. Only every 50th synthetic ticket is assigned, so
one technician's tickets are a small part of the table.

Query:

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

In the 30-ticket it_helpdesk database the index gives no measurable benefit: all 30 rows fit on one table page, so PostgreSQL usually chooses a Seq Scan, because reading that one page is cheaper than reading the index first and then the table. The index is there for when the table grows.

Limitations: one run on one laptop, synthetic data, data already in memory.
Only the technician index was measured. Indexes also make inserts and updates
slightly slower.

Full method and results: [docs/indexing.md](docs/indexing.md).
Raw output: [evidence/indexing_perf_output.txt](evidence/indexing_perf_output.txt).

## 10. Data Validation

The validation script runs 16 tests covering database integrity rules, including:

- Rejection of duplicate email addresses and invalid requester roles.
- Rejection of invalid ticket statuses, priorities, and foreign-key references.
- Rejection of missing or inconsistent resolution timestamps.
- Rejection of ticket statuses that require a technician when none is assigned.
- Rejection of blank ticket titles.
- Rejection of tickets linked to retired computers.
- Rejection of computer records when the part of `computer_code` before the first hyphen differs from `room_code`, enforced by `chk_computer_code_room`.

The script also runs two consistency checks, including a check that each
ticket's current status matches its latest status history entry. It ends
with `ROLLBACK` to discard changes to the sample rows made during testing.

See [tests/validation.sql](tests/validation.sql).
### Delete Protection

`sql/10_data_operations.sql` shows that a row which other rows depend on
cannot be deleted. For example, deleting a requester who still has tickets
fails because the foreign key uses `ON DELETE RESTRICT`. This keeps ticket
history complete: tickets never lose their requester.

## 11. Backup and Recovery

The database can be backed up using PostgreSQL's `pg_dump` utility with the custom archive format.

Example backup command:

```powershell
pg_dump -h localhost -U postgres -d it_helpdesk -Fc -f it_helpdesk.backup
```

To recover the database, create a separate empty database and restore the archive:

```powershell
pg_restore -h localhost -U postgres -d it_helpdesk_restore --no-owner --no-privileges --exit-on-error it_helpdesk.backup
```

Recovery verification includes comparing table counts, ticket records, history records, constraints, indexes, and representative query results.

Backup archives and database credentials should not be committed to 
GitHub.
Full procedure and verification results: [docs/backup-recovery.md](docs/backup-recovery.md).
### CSV Export and Import

`sql/11_import_export.sql` exports a ticket status report to
`exports/ticket_status_report.csv` with `\copy`, then imports the same file
into the table `imported_status_report`. `\copy` runs on the client side, so
it needs no superuser rights. The script uses a relative path, so run `psql`
from the repository root folder.    

## 12. SQL Injection Demonstration

The project demonstrates an SQL injection attack on a deliberately vulnerable
search function and two defenses: a parameterized query and a limited database
role. It runs only in a disposable test database, `it_helpdesk_injection`, never
in `it_helpdesk`.

Run it after loading `sql/01_schema.sql` and `sql/02_sample_data.sql` into the
test database:

    psql -h localhost -U postgres -d it_helpdesk_injection -f sql/09_sql_injection_demo.sql

The final `permission denied` error is expected. It shows the limited role
blocking the attack.

Explanation, results and limits: [docs/sql-injection.md](docs/sql-injection.md).

## 13. Local Demo Application

The `demo-app/` folder contains a small Flask application that presents the
database during the defense. Users log in with a demo account. Requesters
create tickets and follow their own tickets. Technicians see all tickets,
take and resolve them, add comments, and create tickets on behalf of a
requester. Each ticket has a details page with its status history.

- It uses a separate database, `it_helpdesk_demo`, so the main `it_helpdesk`
  database is never changed by testing.
- It connects as the limited role `demo_app` (`sql/12_demo_app_role.sql`),
  not as `postgres`.
- Login accounts are in a demo-only table, `app_accounts`
  (`sql/14_demo_accounts.sql`). Passwords are stored as bcrypt hashes
  (pgcrypto), and the password check runs in SQL. The core schema in
  `01_schema.sql` does not change.
- All queries with user input use parameters, so the injection shown in
  section 12 is not possible through the app.
- Business rules are enforced by the database (constraints and triggers);
  the app only shows the result or the database error.

It is a local demonstration only: the demo passwords are public, there is no
HTTPS, and it runs on the Flask development server.
Setup, demo accounts and limitations: [demo-app/README.md](demo-app/README.md).

## 14. Current Limitations

The current implementation is a relational database project rather than a production help desk application.

It does not include:

- A production web or mobile interface. The `demo-app/` folder contains only a
  small local Flask demo for presenting the database.
- Real user authentication. The demo app has a login page, but with demo
  accounts and public demo passwords (`sql/14_demo_accounts.sql`), not
  university accounts. The main `it_helpdesk` database has no login accounts.
- Email or push notifications.
- File attachments.
- Service-level agreement (SLA) monitoring.
- Multiple simultaneous technician assignments.
- Ticket reopening.

Ticket-history attribution uses the assigned technician rather than an independently authenticated user identity.

The sample data is fictional and is intended for educational demonstration, not real university operations.

## 15. Future Improvements

Possible future development includes:

- A production web interface for submitting and managing tickets.
- Sign-in with university accounts (single sign-on) instead of demo passwords.
- Row-Level Security, so the database itself limits each user to their own tickets.
- Technician dashboards and workload visualization.
- Automatic notifications.
- Additional equipment maintenance reports.
- SLA tracking and ticket escalation.

These extensions are outside the current academic project scope.

## 16. Academic Context

This is an individual academic database project developed for coursework at the American University of Central Asia.

The repository demonstrates relational database design, PostgreSQL implementation, SQL reporting, transaction management, data validation, indexing, and recovery procedures.

The dataset uses fictional individuals and support incidents.

Academic assistance and tool usage should be disclosed in accordance with the course requirements.
