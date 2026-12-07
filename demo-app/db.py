import os

import psycopg


def get_connection():
    """Open a connection as the limited demo_app account."""
    return psycopg.connect(
        host="localhost",
        port=5432,
        dbname="it_helpdesk_demo",
        user="demo_app",
        password=os.environ["DEMO_DB_PASSWORD"],
    )


def change_status(ticket_id, new_status, technician_id):
    """Change a ticket status in ONE statement and report whether it worked.

    The checks are inside the UPDATE's WHERE clause, so they are made at the
    moment of the change. If two technicians click at the same time, the
    second UPDATE waits for the first, then finds the conditions no longer
    true and changes nothing. The database triggers and constraints still
    decide whether the status change itself is allowed.

    Returns True if the ticket was changed, False if no row matched.
    """
    with get_connection() as conn:
        row = conn.execute(
            """
            UPDATE tickets
            SET status = %(new)s,
                assigned_technician_id = %(me)s,
                resolved_at = CASE WHEN %(new)s::text = 'Resolved'
                                   THEN CURRENT_TIMESTAMP END
            WHERE ticket_id = %(id)s
              AND status <> %(new)s
              AND (assigned_technician_id IS NULL
                   OR assigned_technician_id = %(me)s)
            RETURNING ticket_id
            """,
            {"new": new_status, "me": technician_id, "id": ticket_id},
        ).fetchone()
    return row is not None


def create_ticket(requester_id, category_id, computer_id,
                  title, description, location_text, priority):
    """Create a ticket and return its new ID.

    Status and creation time come from the database defaults.
    The database constraints and triggers decide whether the ticket is valid.
    """
    with get_connection() as conn:
        row = conn.execute(
            """
            INSERT INTO tickets
                (requester_id, category_id, computer_id,
                 title, description, location_text, priority)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
            RETURNING ticket_id
            """,
            (requester_id, category_id, computer_id,
             title, description, location_text, priority),
        ).fetchone()
    return row[0]