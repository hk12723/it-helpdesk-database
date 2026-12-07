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
    "tickets_requester_id_fkey": "The chosen requester does not exist.",
    "tickets_computer_id_fkey": "The chosen computer does not exist.",
    "tickets_assigned_technician_id_fkey": "The chosen technician does not exist.",
}

# Technician page filters. The browser sends only the key; the SQL
# condition comes from this fixed list (whitelisting).
TECHNICIAN_VIEWS = {
    "all": ("All tickets", "TRUE"),
    "mine": ("Assigned to me", "t.assigned_technician_id = %(me)s"),
    "unassigned": ("Unassigned", "t.assigned_technician_id IS NULL"),
}


def database_error_message(error):
    """Turn a PostgreSQL error into a message the user can understand."""
    constraint = error.diag.constraint_name
    if constraint in FRIENDLY_MESSAGES:
        return f"Rejected: {FRIENDLY_MESSAGES[constraint]} (database rule: {constraint})"
    # Trigger errors already have readable text from RAISE EXCEPTION.
    reason = error.diag.message_primary or str(error)
    return f"Rejected by the database: {reason}"


def current_user_id(role):
    """Return the chosen user's id if they have this role, otherwise None."""
    if session.get("role") == role:
        return session["user_id"]
    return None


@app.route("/")
def home():
    """Send each user to their own page."""
    message = request.args.get("message")
    role = session.get("role")
    if role == "requester":
        return redirect(url_for("requester_page", message=message))
    if role == "technician":
        return redirect(url_for("technician_page", message=message))
    return redirect(url_for("choose_user"))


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
        return redirect(url_for("home"))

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


# Requester page: only this requester's tickets
@app.route("/requester")
def requester_page():
    requester_id = current_user_id("requester")
    if requester_id is None:
        return redirect(url_for("home"))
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


# Technician page: all tickets, with filters
@app.route("/technician")
def technician_page():
    technician_id = current_user_id("technician")
    if technician_id is None:
        return redirect(url_for("home"))
    view = request.args.get("view", "all")
    if view not in TECHNICIAN_VIEWS:
        view = "all"
    condition = TECHNICIAN_VIEWS[view][1]
    with get_connection() as conn:
        tickets = conn.execute(
            f"""
            SELECT t.ticket_id, t.title,
                   r.first_name || ' ' || r.last_name,
                   c.category_name, t.priority, t.status,
                   COALESCE(te.first_name || ' ' || te.last_name, 'Unassigned'),
                   to_char(t.created_at, 'YYYY-MM-DD'),
                   t.assigned_technician_id
            FROM tickets AS t
            JOIN requesters AS r ON r.requester_id = t.requester_id
            JOIN categories AS c ON c.category_id = t.category_id
            LEFT JOIN technicians AS te ON te.technician_id = t.assigned_technician_id
            WHERE {condition}
            ORDER BY CASE t.status WHEN 'Open' THEN 1
                                   WHEN 'In Progress' THEN 2
                                   ELSE 3 END,
                     t.ticket_id
            """,
            {"me": technician_id},
        ).fetchall()
    return render_template(
        "technician.html",
        tickets=tickets,
        views=TECHNICIAN_VIEWS,
        view=view,
        message=request.args.get("message"),
    )


# Technician id comes from the session, not from the form
@app.route("/change-status", methods=["POST"])
def change_status_route():
    technician_id = current_user_id("technician")
    if technician_id is None:
        return redirect(url_for("home",
                                message="Rejected: only technicians can change a status."))
    view = request.form.get("view", "all")
    if view not in TECHNICIAN_VIEWS:
        view = "all"
    ticket_id = int(request.form["ticket_id"])
    new_status = request.form["new_status"]
    # This first look is only to give a clear message. The real protection
    # is the WHERE clause inside change_status(), which runs at the moment
    # of the update.
    with get_connection() as conn:
        row = conn.execute(
            """
            SELECT t.status, t.assigned_technician_id,
                   te.first_name || ' ' || te.last_name
            FROM tickets AS t
            LEFT JOIN technicians AS te ON te.technician_id = t.assigned_technician_id
            WHERE t.ticket_id = %s
            """,
            (ticket_id,),
        ).fetchone()
    if row is None:
        message = f"Rejected: ticket {ticket_id} does not exist."
        return redirect(url_for("technician_page", view=view, message=message))
    status, assigned_id, assigned_name = row
    if status == new_status:
        message = f"Rejected: ticket {ticket_id} is already {new_status}. Nothing was changed."
        return redirect(url_for("technician_page", view=view, message=message))
    if assigned_id is not None and assigned_id != technician_id:
        message = (f"Rejected: ticket {ticket_id} is assigned to {assigned_name}. "
                   "Only that technician can change it.")
        return redirect(url_for("technician_page", view=view, message=message))
    try:
        if change_status(ticket_id, new_status, technician_id):
            message = f"Ticket {ticket_id} is now {new_status}."
        else:
            # Someone else changed the ticket between our first look and the update.
            message = (f"Rejected: ticket {ticket_id} was changed by another technician "
                       "a moment ago. Nothing was changed. Please check the list again.")
    except psycopg.Error as error:
        message = database_error_message(error)
    return redirect(url_for("technician_page", view=view, message=message))
# Technician page: create a ticket on behalf of a requester
@app.route("/technician/new-ticket")
def technician_new_ticket():
    if current_user_id("technician") is None:
        return redirect(url_for("home"))
    with get_connection() as conn:
        requesters = conn.execute(
            "SELECT requester_id, first_name || ' ' || last_name "
            "FROM requesters ORDER BY last_name, first_name"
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
        "new_ticket.html",
        requesters=requesters,
        categories=categories,
        computers=computers,
        message=request.args.get("message"),
    )


# Requesters create tickets for themselves (id from the session).
# Technicians create a ticket on behalf of a requester (id from the form;
# the foreign key rejects an unknown requester).
@app.route("/create-ticket", methods=["POST"])
def create_ticket_route():
    role = session.get("role")
    if role == "requester":
        requester_id = session["user_id"]
    elif role == "technician":
        requester_id = int(request.form["requester_id"])
    else:
        return redirect(url_for("home", message="Rejected: choose a user first."))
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
        failed = False
    except psycopg.Error as error:
        message = database_error_message(error)
        failed = True
    if role == "technician":
        # Success: show the new ticket in the Unassigned list.
        # Failure: stay on the form so the technician can fix it.
        if failed:
            return redirect(url_for("technician_new_ticket", message=message))
        return redirect(url_for("technician_page", view="unassigned", message=message))
    return redirect(url_for("requester_page", message=message))