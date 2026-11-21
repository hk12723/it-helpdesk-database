# Normalization

The University IT Help Desk database contains seven tables:
requesters, technicians, categories, computers, tickets, comments,
and ticket_status_history.

Normalization organizes data to reduce unnecessary duplication
and prevent insertion, update, and deletion anomalies.

## 1. First Normal Form (1NF)

A table satisfies 1NF when each cell contains one value and there
are no repeating groups.

All seven tables satisfy 1NF:
- Each table has a primary key that uniquely identifies its rows.
- Each column stores one value of its declared data type.
- Each ticket references one requester and one category.
- A ticket references at most one assigned technician and one computer.
- Each comment is stored in a separate row in comments.
- Each status change is stored in a separate row in ticket_status_history.

For example, tickets does not contain comment1, comment2, and
comment3 columns. Adding another comment inserts another row into
comments without changing the table structure.

Names and descriptions may contain several words. They remain
single values for this database's purposes.

## 2. Second Normal Form (2NF)

A table satisfies 2NF when it satisfies 1NF and every non-key
attribute depends on the whole of each candidate key, rather
than only part of a composite candidate key.

A candidate key is a minimal set of columns that uniquely
identifies a row. The primary key is the candidate key selected
as the main identifier.

All seven tables use a single-column primary key:

| Table | Primary key |
|---|---|
| requesters | requester_id |
| technicians | technician_id |
| categories | category_id |
| computers | computer_id |
| tickets | ticket_id |
| comments | comment_id |
| ticket_status_history | history_id |

The design also declares these single-column alternative keys:
- requesters.email: NOT NULL and UNIQUE.
- technicians.email: NOT NULL and UNIQUE.
- categories.category_name: NOT NULL and UNIQUE.

There are no composite candidate keys identified by the current
business rules, so there are no partial-key dependencies.
The tables therefore satisfy 2NF.

computers.computer_code is not a candidate key of the whole table.
A retired computer keeps its last code, so the same code can appear
on a retired row and on an active row. The partial unique index
uq_active_computer_code makes the code unique only among active
computers (WHERE retired_at IS NULL).

## 3. Third Normal Form (3NF)

A table satisfies 3NF when it satisfies 2NF and does not contain
a dependency in which a non-key attribute determines another
non-key attribute.

More precisely, for each non-trivial functional dependency X -> A,
X must be a superkey or A must belong to a candidate key.

Under the documented business rules, each table stores facts
about its own subject:

| Table | Facts stored |
|---|---|
| requesters | Requester names, email, and requester role |
| technicians | Technician names and email |
| categories | Category name and description |
| computers | Current computer code, room code, location text, and retirement time |
| tickets | Reported problem, references, priority, status, and timestamps |
| comments | Ticket reference, author reference, comment text, and timestamp |
| ticket_status_history | Ticket reference, old and new status, assigned technician, and timestamp |

Requester names and emails are stored in requesters, rather than
copied into every ticket.

Technician names and emails are stored in technicians, rather than
copied into tickets, comments, and ticket_status_history.

Category names and descriptions are stored in categories, rather
than repeated in tickets.

Current computer details are stored in computers. Tickets reference
the permanent computer_id rather than using the changeable code
as the computer's identity.

These choices avoid transitive dependencies such as:

ticket_id -> requester_id -> requester email

The tickets table stores requester_id, but requester email is
obtained by joining tickets with requesters.

### Ticket location and computer location

computers.location_text describes the computer's current location.

tickets.location_text records where the problem was reported.

These attributes represent different facts. Moving a computer
changes its current location but does not change previous tickets.

Therefore, computer_id does not determine the historical location
of every ticket associated with that computer.

### Deliberate exception: computers.room_code

A computer label such as 423-01 contains the room number 423.
The table also stores room_code. Under the documented rule, this gives:

computer_id -> computer_code -> room_code

This is a transitive dependency: a non-key attribute (computer_code)
determines another non-key attribute (room_code). Strictly, the
computers table therefore does not satisfy 3NF.

The column is kept on purpose, to make room-based queries simple
and readable. The redundancy is controlled:
- The constraint chk_computer_code_room rejects a row where room_code
  differs from the part of computer_code before the first "-".
- When a computer moves, computer_code, room_code and location_text
  must be updated together.

The constraint prevents inconsistent rows, but it does not remove the
redundancy. The strictly normalized alternative is to drop room_code
and derive the room with split_part(computer_code, '-', 1).

### Current status and status history

tickets.status stores the ticket's current state.

ticket_status_history stores individual status-change events.

The current status can also be found from the latest history row.
This is a redundancy across two tables, not a dependency inside one
table, so it does not by itself violate 3NF. It requires consistency
controls.

The triggers trg_ticket_created and trg_ticket_status_changed write
the history rows in the same transaction as the ticket change.
The first row of each ticket records its creation (old status empty,
new status Open). The validation script checks that every ticket's
current status equals its latest history status.

## 4. Anomalies Avoided

### Update anomaly

If a requester's email were copied into every ticket, changing it
would require updating multiple rows.

In this design, the email is updated once in requesters.

### Insertion anomaly

If computer information existed only inside tickets, a computer
could not be registered until someone reported a problem.

The computers table allows a computer to be registered before
it has any tickets.

Similarly, technicians and categories can exist before they
are associated with tickets.

### Deletion anomaly

If category details existed only inside tickets, deleting the
last ticket in a category could remove the category's definition.

The categories table preserves that definition independently.

All foreign keys use ON DELETE RESTRICT, so a requester, technician,
category, or computer that is still referenced by tickets cannot be
deleted. This protects the historical records.

## 5. Conclusion

Under the documented business rules, all tables satisfy 1NF and 2NF.
All tables satisfy 3NF except computers, which keeps the deliberate,
controlled redundancy room_code described above.

Foreign keys connect related records without copying their
descriptive details into other tables.

Normalization does not enforce every business rule. Status
transitions, history consistency, timestamps, and computer
retirement rules are enforced by CHECK constraints, a partial unique
index, and three triggers, and are tested in tests/validation.sql.