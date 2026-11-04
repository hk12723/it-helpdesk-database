# University IT Help Desk Ticket Management Database

## Purpose
This individual academic project models an IT help desk for a university.
It records technical problems reported by students and staff, assigns
technicians, and tracks investigation notes and ticket status changes.

## Example workflow
1. A student or staff member reports a technical problem and its location.
2. The ticket receives a category and priority.
3. A technician is assigned.
4. The technician investigates and adds comments.
5. The ticket is marked as resolved, with its status history preserved.

## Current scope
- Requesters: students and university staff
- IT technicians
- Problem categories
- Tickets with priority, location, and status
- Technician comments
- Ticket status history
- SQL reports, transactions, indexing, and backup/restore

## Tools
- PostgreSQL
- PSQL Tool inside pgAdmin 4
- Git and GitHub

## Future development
A web interface where students and staff submit tickets and technicians
view their assigned work. Login, dashboards, and notifications are outside
the current database project.