# Data Dictionary

This dictionary describes the PostgreSQL schema created by `sql/01_schema.sql`.
All identifier columns are `INTEGER GENERATED ALWAYS AS IDENTITY`.
Every foreign key uses `ON DELETE RESTRICT`, so a record that is still referenced cannot be deleted.

## 1. requesters
Stores university account holders who submit tickets.

| Column | Data type | Constraints |
|---|---|---|
| requester_id | INTEGER | Identity, primary key |
| first_name | VARCHAR(100) | NOT NULL |
| last_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |
| requester_role | VARCHAR(20) | NOT NULL; Student, Faculty, or Staff |

`Faculty` includes professors and teaching staff.
Authentication is not part of this database, and no passwords are stored.

## 2. technicians
Stores IT support workers who handle tickets.

| Column | Data type | Constraints |
|---|---|---|
| technician_id | INTEGER | Identity, primary key |
| first_name | VARCHAR(100) | NOT NULL |
| last_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |

Requesters and technicians are separate tables in this simplified design.

## 3. categories
Stores the types of technical problems.

| Column | Data type | Constraints |
|---|---|---|
| category_id | INTEGER | Identity, primary key |
| category_name | VARCHAR(100) | NOT NULL, UNIQUE |
| description | TEXT | Optional |

## 4. computers
Stores university computers.

| Column | Data type | Constraints |
|---|---|---|
| computer_id | INTEGER | Identity, primary key |
| computer_code | VARCHAR(30) | NOT NULL; unique among active computers only |
| room_code | VARCHAR(20) | NOT NULL |
| location_text | TEXT | Optional |
| retired_at | TIMESTAMPTZ | NULL while the computer is in service |

### Rules
- `computer_id` identifies the physical computer permanently.
- `computer_code` is its current university label, such as `423-01`.
- The partial unique index `uq_active_computer_code` makes `computer_code` unique only while `retired_at IS NULL`. A retired computer's code can therefore be reused by a replacement.
- A computer is retired by setting `retired_at`. Retired records are kept, so old tickets keep their `computer_id` reference.
- A replacement physical computer receives a new `computer_id`.
- Trigger `trg_validate_ticket_computer` rejects a new or changed ticket reference to a retired computer.
- `room_code` repeats the room part of `computer_code` (for example, `423` in `423-01`). The constraint `chk_computer_code_room` rejects a row where the two disagree.
- - When a computer moves to another room, update `computer_code`, `room_code`, and `location_text` in the same `UPDATE`. Changing the room part of the code without changing `room_code` is rejected by `chk_computer_code_room`.
- The database does not keep a history of computer moves or past codes.

## 5. tickets
Stores technical problems reported by university account holders.

| Column | Data type | Constraints |
|---|---|---|
| ticket_id | INTEGER | Identity, primary key |
| requester_id | INTEGER | NOT NULL; foreign key to requesters |
| category_id | INTEGER | NOT NULL; foreign key to categories |
| assigned_technician_id | INTEGER | Optional; foreign key to technicians |
| computer_id | INTEGER | Optional; foreign key to computers |
| title | VARCHAR(200) | NOT NULL; not blank |
| description | TEXT | NOT NULL |
| location_text | TEXT | Optional; where the problem was reported |
| priority | VARCHAR(10) | NOT NULL; default Medium; Low, Medium, or High |
| status | VARCHAR(20) | NOT NULL; default Open; Open, In Progress, or Resolved |
| created_at | TIMESTAMPTZ | NOT NULL; default current timestamp |
| resolved_at | TIMESTAMPTZ | Optional until resolved |

### Rules
- A new ticket must start as Open and may have no assigned technician.
- In Progress and Resolved tickets must have an assigned technician (`chk_ticket_assignment`).
- The only allowed status changes are Open → In Progress and In Progress → Resolved. Trigger `trg_ticket_status_changed` enforces this.
- Resolved tickets do not reopen. A recurring problem creates a new ticket.
- A Resolved ticket must have `resolved_at`; for other statuses `resolved_at` must be NULL (`chk_ticket_resolution`).
- `resolved_at` cannot be earlier than `created_at` (`chk_resolution_time`).
- `computer_id` may be NULL for problems unrelated to a specific computer.
- `location_text` records where the problem was reported. Moving a computer does not change the location in its previous tickets.

## 6. comments
Stores investigation notes written by technicians.

| Column | Data type | Constraints |
|---|---|---|
| comment_id | INTEGER | Identity, primary key |
| ticket_id | INTEGER | NOT NULL; foreign key to tickets |
| technician_id | INTEGER | NOT NULL; foreign key to technicians |
| comment_text | TEXT | NOT NULL; not blank |
| created_at | TIMESTAMPTZ | NOT NULL; default current timestamp |

- A ticket can have multiple comments.
- Each comment belongs to one ticket and has one technician as its author.
- Any technician may comment, even if not assigned to the ticket.

## 7. ticket_status_history
Stores a record of each ticket's creation and status changes.

| Column | Data type | Constraints |
|---|---|---|
| history_id | INTEGER | Identity, primary key |
| ticket_id | INTEGER | NOT NULL; foreign key to tickets |
| old_status | VARCHAR(20) | NULL for the first row; otherwise Open, In Progress, or Resolved |
| new_status | VARCHAR(20) | NOT NULL; Open, In Progress, or Resolved |
| changed_by | INTEGER | Optional; foreign key to technicians |
| changed_at | TIMESTAMPTZ | NOT NULL; default current timestamp |

### Rules
- - Rows are created automatically by triggers. The schema does not block manual inserts, so scripts and applications must not insert history rows directly.
- Trigger `trg_ticket_created` writes the first row when a ticket is created: `old_status` is NULL, `new_status` is Open, and `changed_by` is NULL.
- Trigger `trg_ticket_status_changed` writes one row for each valid status change, in the same transaction as the ticket update. If the transaction is rolled back, the history row is rolled back too.
- `old_status` must differ from `new_status` (`chk_status_changed`).
- `changed_by` stores the technician assigned to the ticket at the time of the change. It is **not** an authenticated user identity.

## 8. Triggers and indexes

| Object | Table | Purpose |
|---|---|---|
| trg_ticket_created | tickets | Records the initial Open status |
| trg_ticket_status_changed | tickets | Validates transitions and records each status change |
| trg_validate_ticket_computer | tickets | Rejects new or changed references to retired computers |
| uq_active_computer_code | computers | Unique `computer_code` among active computers |
| chk_computer_code_room | computers | `room_code` must equal the part of `computer_code` before the first `-` |
| idx_tickets_technician | tickets | Created by `sql/06_indexes.sql` |
| idx_tickets_status | tickets | Created by `sql/06_indexes.sql` |
| idx_tickets_created_at | tickets | Created by `sql/06_indexes.sql` |
| idx_tickets_computer | tickets | Created by `sql/06_indexes.sql` |