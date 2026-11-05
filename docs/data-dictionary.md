# Data Dictionary

## 1. requesters
Stores university account holders who submit tickets.

| Column | Data type | Constraints |
|---|---|---|
| requester_id | INTEGER | Identity, primary key |
| first_name | VARCHAR(100) | NOT NULL |
| last_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |
| requester_type | VARCHAR(20) | NOT NULL; Student, Faculty, or Staff |

## 2. technicians
Stores IT support workers who handle tickets.

| Column | Data type | Constraints |
|---|---|---|
| technician_id | INTEGER | Identity, primary key |
| first_name | VARCHAR(100) | NOT NULL |
| last_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |

## 3. categories
Stores the types of technical problems.

| Column | Data type | Constraints |
|---|---|---|
| category_id | INTEGER | Identity, primary key |
| category_name | VARCHAR(50) | NOT NULL, UNIQUE |
| description | TEXT | Optional |
## 4. tickets

Stores technical problems reported by university account holders.

| Column | Data type | Constraints |
| :--- | :--- | :--- |
| ticket_id | INTEGER | Identity, primary key |
| requester_id | INTEGER | NOT NULL; foreign key to requesters |
| assigned_technician_id | INTEGER | Optional; foreign key to technicians |
| category_id | INTEGER | NOT NULL; foreign key to categories |
| computer_id | INTEGER | Optional; foreign key to computers |
| title | VARCHAR(200) | NOT NULL |
| description | TEXT | NOT NULL |
| location | VARCHAR(150) | NOT NULL |
| priority | VARCHAR(10) | NOT NULL; Low, Medium, or High |
| status | VARCHAR(20) | NOT NULL; default Open; Open, In Progress, or Resolved |
| created_at | TIMESTAMPTZ | NOT NULL; default current timestamp |
| resolved_at | TIMESTAMPTZ | Optional until resolved |

### Rules

- A new ticket starts as Open and may have no assigned technician.
- In Progress and Resolved tickets must have an assigned technician.
- Status progresses from Open to In Progress to Resolved.
- Every status change must be recorded in ticket_status_history.
- The status update and history entry must occur in one transaction.
- Resolved tickets must have a resolved_at timestamp.
- For other statuses, resolved_at must be NULL.
- resolved_at cannot be earlier than created_at.
- computer_id may be NULL for problems unrelated to a specific computer.
- location records where the problem was reported.
- Moving a computer does not change the location in its previous tickets.

## 1. requesters
Stores university account holders who submit tickets.

| Column | Data type | Constraints |
|---|---|---|
| requester_id | INTEGER | Identity, primary key |
| first_name | VARCHAR(100) | NOT NULL |
| last_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |
| requester_type | VARCHAR(20) | NOT NULL; Student, Faculty, or Staff |

## 2. technicians
Stores IT support workers who handle tickets.

| Column | Data type | Constraints |
|---|---|---|
| technician_id | INTEGER | Identity, primary key |
| first_name | VARCHAR(100) | NOT NULL |
| last_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |

## 3. categories
Stores the types of technical problems.

| Column | Data type | Constraints |
|---|---|---|
| category_id | INTEGER | Identity, primary key |
| category_name | VARCHAR(50) | NOT NULL, UNIQUE |
| description | TEXT | Optional |
## 5. comments
Stores investigation notes written by technicians.

| Column | Data type | Constraints |
|---|---|---|
| comment_id | INTEGER | Identity, primary key |
| ticket_id | INTEGER | NOT NULL; foreign key to tickets |
| technician_id | INTEGER | NOT NULL; foreign key to technicians |
| comment_text | TEXT | NOT NULL |
| created_at | TIMESTAMPTZ | NOT NULL; default current timestamp |

A ticket can have multiple comments.
Each comment belongs to one ticket and has one technician as its author.
Any technician may contribute a comment, even if not assigned to the ticket.

## 6. ticket_status_history
Stores a record of each ticket status change.

| Column | Data type | Constraints |
|---|---|---|
| history_id | INTEGER | Identity, primary key |
| ticket_id | INTEGER | NOT NULL; foreign key to tickets |
| old_status | VARCHAR(20) | NOT NULL; Open, In Progress, or Resolved |
| new_status | VARCHAR(20) | NOT NULL; Open, In Progress, or Resolved |
| changed_by | INTEGER | NOT NULL; foreign key to technicians |
| changed_at | TIMESTAMPTZ | NOT NULL; default current timestamp |

Only these transitions are allowed:
- Open → In Progress
- In Progress → Resolved

The initial creation of an Open ticket is represented by tickets.created_at.
History entries record subsequent status changes.
The ticket update and its history entry must occur in one transaction.
## 7. computers
Stores university computers and their current locations.

| Column | Data type | Constraints |
|---|---|---|
| computer_id | INTEGER | Identity, primary key |
| computer_code | VARCHAR(30) | UNIQUE; may be NULL for retired computers |
| location | VARCHAR(150) | NOT NULL |
| is_active | BOOLEAN | NOT NULL; default TRUE |

### Rules
- computer_id identifies the physical computer permanently.
- computer_code represents its current university label, such as 423-14.
- Active computers must have a computer_code.
- Moving a computer changes its code and location, not its computer_id.
- When a computer is retired, is_active becomes FALSE.
- Its code is cleared before being assigned to a replacement computer.
- Retired computer records are kept to preserve ticket history.
- A replacement computer receives a new computer_id.