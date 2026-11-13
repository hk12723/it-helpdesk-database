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

The nullable computers.computer_code is not a candidate key for
all computer records because retired computers may have no code.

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
| requesters | Requester names, email, and requester type |
| technicians | Technician names and email |
| categories | Category name and description |
| computers | Current computer code, current location, and active state |
| tickets | Reported problem, references, priority, status, and timestamps |
| comments | Ticket reference, author reference, comment text, and timestamp |
| ticket_status_history | Ticket reference, old and new status, actor, and timestamp |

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

computers.location describes the computer's current location.

tickets.location records where the problem was reported.

These attributes represent different facts. Moving a computer
changes its current location but does not change previous tickets.

Therefore, computer_id does not determine the historical location
of every ticket associated with that computer.

The computer_code is treated as a university label. Although a
label such as 423-14 includes room information, the database does
not store separately derived room-number or computer-number columns.

### Current status and status history

tickets.status stores the ticket's current state.

ticket_status_history stores individual status-change events.

Keeping the current status alongside its history requires
consistency controls, but does not by itself violate 3NF.

Every status change must update tickets and insert its history
entry in the same transaction.

The initial Open state is represented by tickets.created_at.
History entries record subsequent changes.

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

Historical record retention and permitted deletions must also
be protected by the project's deletion policy and foreign keys.

## 5. Conclusion

Under the documented business rules, the seven tables satisfy
1NF, 2NF, and 3NF.

Foreign keys connect related records without copying their
descriptive details into other tables.

Normalization does not enforce every business rule. Status
transitions, history consistency, timestamps, and computer
retirement rules require additional database constraints or
transaction logic.