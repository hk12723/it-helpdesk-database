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