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
    """Change a ticket status.

    The database triggers and constraints decide whether the change is allowed.
    """
    with get_connection() as conn:
        conn.execute(
            """
            UPDATE tickets
            SET status = %s,
                assigned_technician_id = %s,
                resolved_at = CASE WHEN %s::text = 'Resolved'
                                   THEN CURRENT_TIMESTAMP END
            WHERE ticket_id = %s
            """,
            (new_status, technician_id, new_status, ticket_id),
        )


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