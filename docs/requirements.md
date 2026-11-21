# University IT Help Desk — Business Rules

1. Anyone with a valid university account can submit a ticket,
   including students, professors, and other university staff.
   Each requester has a unique university email address.
   University account authentication is outside this database project's scope.

2. Each ticket belongs to exactly one requester.
   A requester can submit multiple tickets.

3. Each ticket must have a title, description, category,
   and creation timestamp.
   A ticket may also record the location where the problem was reported.
   The location is optional, because some problems, such as account
   problems, have no physical location.

4. Each ticket has one priority: Low, Medium, or High.
   The default priority is Medium.

5. A new ticket starts with the status Open.
   It may initially have no assigned technician.

6. Each ticket can have at most one assigned technician at a time.
   A technician can handle multiple tickets.

7. The ticket lifecycle is Open → In Progress → Resolved.
   No other status change is allowed. The database enforces this
   with a trigger.
   Resolved tickets cannot reopen in this version.
   If the problem returns, the requester creates a new ticket.

8. A ticket must have an assigned technician before its status
   becomes In Progress or Resolved.

9. Technicians can add investigation comments to tickets.
   Each comment records the ticket, author, text, and creation timestamp.
   Any technician may comment, even if not assigned to the ticket.

10. Every status change must be recorded in the ticket's status history.
    The database records it automatically, in the same transaction as
    the status change. The history also contains one first row for the
    creation of the ticket (Open).
    Resolving a ticket must also record its resolution timestamp,
    which cannot be earlier than the creation timestamp.
    The history stores the technician assigned at the time of the change.
    It does not identify an authenticated user.

11. Each university computer has a permanent internal computer_id.
    Every active computer must have a current computer_code,
    such as 423-14, and no two active computers may share a code.
    When a computer is retired, its record is kept to preserve
    ticket history. A retired computer keeps its last code, but that
    code may be reused by a replacement computer.

12. A computer's code and current location can change when it moves.
    Its internal computer_id remains unchanged.
    The database does not keep a history of past codes or moves.

13. A ticket may reference one university computer.
    One computer can be associated with multiple tickets.
    Tickets unrelated to a specific computer leave computer_id empty.

14. The location stored in a ticket represents where the problem
    was reported and does not change when the computer moves.

15. A replacement computer receives a new computer_id, even if
    it occupies the same position and reuses the previous code.

16. A new ticket, or a ticket whose computer is changed, cannot
    reference a retired computer. The database enforces this with a trigger.
    Existing tickets keep their reference to a computer that is retired later.

17. A record that is still referenced by another record cannot be deleted.
    For example, a requester, technician, category, or computer
    that has tickets cannot be removed.