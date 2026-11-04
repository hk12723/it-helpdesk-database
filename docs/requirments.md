# University IT Help Desk — Business Rules

1. Anyone with a valid university account can submit a ticket,
   including students, professors, and other university staff.
   Each requester has a unique university email address.
   University account authentication is outside this database project's scope.

2. Each ticket belongs to exactly one requester.
   A requester can submit multiple tickets.

3. Each ticket must have a title, description, location,
   category, and creation timestamp.

4. Each ticket has one priority: Low, Medium, or High.

5. A new ticket starts with the status Open.
   It may initially have no assigned technician.

6. Each ticket can have at most one assigned technician at a time.
   A technician can handle multiple tickets.

7. The ticket lifecycle is Open → In Progress → Resolved.
   Resolved tickets cannot reopen in this version.
   If the problem returns, the requester creates a new ticket.

8. A ticket must have an assigned technician before its status
   becomes In Progress or Resolved.

9. Technicians can add investigation comments to tickets.
   Each comment records the ticket, author, text, and creation timestamp.

10. Every status change must be recorded in the ticket's status history.
    Resolving a ticket must also record its resolution timestamp.