import os

import psycopg
from flask import Flask, redirect, render_template, request, session, url_for

from db import change_status, create_ticket, get_connection

app = Flask(__name__)
# Signs the session cookie so the browser cannot change it.
# A new random key at each start means everyone chooses a user again
# after a restart. That is acceptable for a local demo.
app.secret_key = os.urandom(32)


# Friendly text for database constraints a user can trigger.
# The database still enforces every rule; the app only explains it.
FRIENDLY_MESSAGES = {
    "chk_ticket_title": "Please enter a title for your ticket.",
    "chk_ticket_priority": "Priority must be Low, Medium or High.",
    "chk_ticket_status": "Status must be Open, In Progress or Resolved.",
    "chk_ticket_assignment": "A ticket needs a technician before it can be In Progress or Resolved.",
    "chk_ticket_resolution": "Only a Resolved ticket can have a resolution time.",
    "chk_resolution_time": "The resolution time cannot be earlier than the creation time.",
    "tickets_category_id_fkey": "The chosen category does not exist.",
    "tickets_computer_id_fkey": "The chosen computer does not exist.",
    "tickets_assigned_technician_id_fkey": "The chosen technician does not exist.",
}


def database_error_message(error):
    """Turn a PostgreSQL error into a message the user can understand."""
    constraint = error.diag.constraint_name
    if constraint in FRIENDLY_MESSAGES:
        return f"Rejected: {FRIENDLY_MESSAGES[constraint]} (database rule: {constraint})"
    # Trigger errors already have readable text from RAISE EXCEPTION.
    reason = error.diag.message_primary or str(error)
    return f"Rejected by the database: {reason}"


# NEW
def current_user_id(role):
    """Return the chosen user's id if they have this role, otherwise None."""
    if session.get("role") == role:
        return session["user_id"]
    return None


# Demo user switcher (not authentication)
@app.route("/choose", methods=["GET", "POST"])
def choose_user():
    if request.method == "POST":
        role = request.form.get("role")
        user_id = int(request.form["user_id"])
        row = None
        with get_connection() as conn:
            if role == "requester":
                row = conn.execute(
                    "SELECT first_name || ' ' || last_name FROM requesters "
                    "WHERE requester_id = %s",
                    (user_id,),
                ).fetchone()
            elif role == "technician":
                row = conn.execute(
                    "SELECT first_name || ' ' || last_name FROM technicians "
                    "WHERE technician_id = %s",
                    (user_id,),
                ).fetchone()
        if row is None:
            return redirect(url_for("choose_user", message="Rejected: unknown user."))
        session.clear()
        session["role"] = role
        session["user_id"] = user_id
        session["name"] = row[0]
        return redirect(url_for("ticket_list"))

    with get_connection() as conn:
        requesters = conn.execute(
            "SELECT requester_id, first_name || ' ' || last_name "
            "FROM requesters ORDER BY last_name, first_name"
        ).fetchall()
        technicians = conn.execute(
            "SELECT technician_id, first_name || ' ' || last_name "
            "FROM technicians ORDER BY last_name, first_name"
        ).fetchall()
    return render_template(
        "choose.html",
        requesters=requesters,
        technicians=technicians,
        message=request.args.get("message"),
    )


@app.route("/switch-user")
def switch_user():
    session.clear()
    return redirect(url_for("choose_user"))


# NEW: requester page, shows only this requester's tickets
@app.route("/requester")
def requester_page():
    requester_id = current_user_id("requester")
    if requester_id is None:
        return redirect(url_for("ticket_list"))
    with get_connection() as conn:
        my_tickets = conn.execute(
            """
            SELECT t.ticket_id, t.title, c.category_name, t.priority, t.status,
                   to_char(t.created_at, 'YYYY-MM-DD HH24:MI'),
                   COALESCE(te.first_name || ' ' || te.last_name, 'Not assigned yet')
            FROM tickets AS t
            JOIN categories AS c ON c.category_id = t.category_id
            LEFT JOIN technicians AS te ON te.technician_id = t.assigned_technician_id
            WHERE t.requester_id = %s
            ORDER BY t.created_at DESC
            """,
            (requester_id,),
        ).fetchall()
        categories = conn.execute(
            "SELECT category_id, category_name FROM categories ORDER BY category_name"
        ).fetchall()
        computers = conn.execute(
            """
            SELECT computer_id,
                   computer_code || CASE WHEN retired_at IS NOT NULL
                                         THEN ' (retired)' ELSE '' END
            FROM computers
            ORDER BY computer_code
            """
        ).fetchall()
    return render_template(
        "requester.html",
        my_tickets=my_tickets,
        categories=categories,
        computers=computers,
        message=request.args.get("message"),
    )


@app.route("/")
def ticket_list():
    if "role" not in session:
        return redirect(url_for("choose_user"))
    message = request.args.get("message")
    # NEW: requesters have their own page
    if session["role"] == "requester":
        return redirect(url_for("requester_page", message=message))
    with get_connection() as conn:
        tickets = conn.execute(
            """
            SELECT t.ticket_id, t.title, t.status, t.priority,
                   r.first_name || ' ' || r.last_name AS requester
            FROM tickets AS t
            JOIN requesters AS r ON r.requester_id = t.requester_id
            ORDER BY t.ticket_id
            """
        ).fetchall()
        requesters = conn.execute(
            "SELECT requester_id, first_name || ' ' || last_name "
            "FROM requesters ORDER BY requester_id"
        ).fetchall()
        categories = conn.execute(
            "SELECT category_id, category_name FROM categories ORDER BY category_name"
        ).fetchall()
        computers = conn.execute(
            """
            SELECT computer_id,
                   computer_code || CASE WHEN retired_at IS NOT NULL
                                         THEN ' (retired)' ELSE '' END
            FROM computers
            ORDER BY computer_code
            """
        ).fetchall()
    return render_template(
        "tickets.html",
        tickets=tickets,
        requesters=requesters,
        categories=categories,
        computers=computers,
        message=message,
    )


@app.route("/change-status", methods=["POST"])
def change_status_route():
    ticket_id = int(request.form["ticket_id"])
    new_status = request.form["new_status"]
    technician_id = int(request.form["technician_id"])
    try:
        change_status(ticket_id, new_status, technician_id)
        message = f"Ticket {ticket_id} is now {new_status}."
    except psycopg.Error as error:
                message = database_error_message(error)
    return redirect(url_for("ticket_list", message=message))


# CHANGED: requester id comes from the session, not from the form
@app.route("/create-ticket", methods=["POST"])
def create_ticket_route():
    requester_id = current_user_id("requester")
    if requester_id is None:
        return redirect(url_for("ticket_list",
                                message="Rejected: only requesters can create tickets."))
    category_id = int(request.form["category_id"])
    computer_id = int(request.form["computer_id"]) if request.form["computer_id"] else None
    title = request.form["title"]
    description = request.form["description"]
    location_text = request.form["location_text"] or None
    priority = request.form["priority"]
    try:
        new_id = create_ticket(requester_id, category_id, computer_id,
                               title, description, location_text, priority)
        message = f"Ticket {new_id} was created with status Open."
    except psycopg.Error as error:
        message = database_error_message(error)
    return redirect(url_for("requester_page", message=message))