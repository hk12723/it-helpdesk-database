import os

import psycopg
from flask import Flask, flash, redirect, render_template, request, session, url_for

from db import change_status, create_ticket, get_connection

app = Flask(__name__)
# Signs the session cookie so the browser cannot change it.
# A new random key at each start means everyone chooses a user again
# after a restart. That is acceptable for a local demo.
app.secret_key = os.urandom(32)

# Longest description or comment the app accepts. It keeps the database
# free of huge junk texts. The forms use the same limit (maxlength).
MAX_TEXT = 2000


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
    "chk_comment_text": "Please write a comment before saving it.",
    "comments_ticket_id_fkey": "The ticket does not exist.",
}

# Technician page filters. The browser sends only the key; the SQL
# condition comes from this fixed list (whitelisting).
TECHNICIAN_VIEWS = {
    "all": ("All tickets", "TRUE"),
    "mine": ("Assigned to me", "t.assigned_technician_id = %(me)s"),
    "unassigned": ("Unassigned", "t.assigned_technician_id IS NULL"),
}


@app.after_request
def add_security_headers(response):
    """Basic browser protections for every page."""
    # Other websites may not show this app inside a frame (clickjacking).
    response.headers["X-Frame-Options"] = "DENY"
    # The browser must not guess a different file type than the server says.
    response.headers["X-Content-Type-Options"] = "nosniff"
    # Load styles, scripts and images only from this app.
    response.headers["Content-Security-Policy"] = "default-src 'self'; frame-ancestors 'none'"
    return response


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


def load_form_choices(conn):
    """Categories and computers for the new-ticket form."""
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
    return categories, computers


@app.route("/")
def home():
    """Send each user to their own page."""
    role = session.get("role")
    if role == "requester":
        return redirect(url_for("requester_page"))
    if role == "technician":
        return redirect(url_for("technician_page"))
    return redirect(url_for("choose_user"))


# Demo user switcher (not authentication)
@app.route("/choose", methods=["GET", "POST"])
def choose_user():
    if request.method == "POST":
        role = request.form.get("role")
        # type=int gives None instead of crashing when the value is not a number.
        user_id = request.form.get("user_id", type=int)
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
            flash("Rejected: unknown user.")
            return redirect(url_for("choose_user"))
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
    )


@app.route("/switch-user")
def switch_user():
    session.clear()
    return redirect(url_for("choose_user"))


def render_requester_page(requester_id, form_data=None, status=200):
    """Show the requester page. After an error, form_data refills the form."""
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
        categories, computers = load_form_choices(conn)
    page = render_template(
        "requester.html",
        my_tickets=my_tickets,
        categories=categories,
        computers=computers,
        form_data=form_data,
        max_text=MAX_TEXT,
    )
    return page, status


# Requester page: only this requester's tickets
@app.route("/requester")
def requester_page():
    requester_id = current_user_id("requester")
    if requester_id is None:
        return redirect(url_for("home"))
    return render_requester_page(requester_id)


# Technician page: all tickets, with filters
@app.route("/technician")
def technician_page():
    technician_id = current_user_id("technician")
    if technician_id is None:
        return redirect(url_for("home"))
    view = request.args.get("view", "all")
    if view not in TECHNICIAN_VIEWS:
        view = "all"
    # Remembered so "Back to tickets" on the details page returns to this tab.
    session["last_view"] = view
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
    )


# Technician id comes from the session, not from the form
@app.route("/change-status", methods=["POST"])
def change_status_route():
    technician_id = current_user_id("technician")
    if technician_id is None:
        flash("Rejected: only technicians can change a status.")
        return redirect(url_for("home"))
    view = request.form.get("view", "all")
    if view not in TECHNICIAN_VIEWS:
        view = "all"
    ticket_id = request.form.get("ticket_id", type=int)
    new_status = request.form.get("new_status", "")
    if ticket_id is None:
        flash("Rejected: invalid ticket number.")
        return redirect(url_for("technician_page", view=view))

    def go_back():
        # Return to the details page if the button was there; otherwise to
        # the list. Only these two fixed places are possible.
        if request.form.get("return_to") == "detail":
            return redirect(url_for("ticket_detail", ticket_id=ticket_id))
        return redirect(url_for("technician_page", view=view))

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
        flash(f"Rejected: ticket {ticket_id} does not exist.")
        return redirect(url_for("technician_page", view=view))
    status, assigned_id, assigned_name = row
    if status == new_status:
        flash(f"Rejected: ticket {ticket_id} is already {new_status}. Nothing was changed.")
        return go_back()
    if assigned_id is not None and assigned_id != technician_id:
        flash(f"Rejected: ticket {ticket_id} is assigned to {assigned_name}. "
              "Only that technician can change it.")
        return go_back()
    try:
        if change_status(ticket_id, new_status, technician_id):
            message = f"Ticket {ticket_id} is now {new_status}."
        else:
            # Someone else changed the ticket between our first look and the update.
            message = (f"Rejected: ticket {ticket_id} was changed by another technician "
                       "a moment ago. Nothing was changed. Please check the list again.")
    except psycopg.Error as error:
        message = database_error_message(error)
    flash(message)
    return go_back()


# Ticket details: description, location, computer, history and comments.
# Technicians may open any ticket; requesters only their own.
@app.route("/ticket/<int:ticket_id>")
def ticket_detail(ticket_id):
    role = session.get("role")
    if role is None:
        return redirect(url_for("home"))
    with get_connection() as conn:
        ticket = conn.execute(
            """
            SELECT t.ticket_id, t.title, t.description, t.status, t.priority,
                   c.category_name,
                   r.first_name || ' ' || r.last_name,
                   COALESCE(te.first_name || ' ' || te.last_name, 'Not assigned yet'),
                   COALESCE(t.location_text, '-'),
                   COALESCE(co.computer_code, '-'),
                   to_char(t.created_at, 'YYYY-MM-DD HH24:MI'),
                   COALESCE(to_char(t.resolved_at, 'YYYY-MM-DD HH24:MI'), '-'),
                   t.requester_id,
                   t.assigned_technician_id
            FROM tickets AS t
            JOIN categories AS c ON c.category_id = t.category_id
            JOIN requesters AS r ON r.requester_id = t.requester_id
            LEFT JOIN technicians AS te ON te.technician_id = t.assigned_technician_id
            LEFT JOIN computers AS co ON co.computer_id = t.computer_id
            WHERE t.ticket_id = %s
            """,
            (ticket_id,),
        ).fetchone()
        # A requester gets the same answer for "not yours" and "does not
        # exist", so ticket numbers cannot be used to find other people's tickets.
        if ticket is None or (role == "requester" and ticket[12] != session["user_id"]):
            flash("Rejected: ticket not found.")
            return redirect(url_for("home"))
        history = conn.execute(
            """
            SELECT to_char(h.changed_at, 'YYYY-MM-DD HH24:MI'),
                   COALESCE(h.old_status, '(created)'),
                   h.new_status,
                   COALESCE(te.first_name || ' ' || te.last_name, '-')
            FROM ticket_status_history AS h
            LEFT JOIN technicians AS te ON te.technician_id = h.changed_by
            WHERE h.ticket_id = %s
            ORDER BY h.changed_at, h.history_id
            """,
            (ticket_id,),
        ).fetchall()
        comments = conn.execute(
            """
            SELECT to_char(cm.created_at, 'YYYY-MM-DD HH24:MI'),
                   te.first_name || ' ' || te.last_name,
                   cm.comment_text
            FROM comments AS cm
            JOIN technicians AS te ON te.technician_id = cm.technician_id
            WHERE cm.ticket_id = %s
            ORDER BY cm.created_at, cm.comment_id
            """,
            (ticket_id,),
        ).fetchall()
    return render_template(
        "ticket.html",
        t=ticket,
        history=history,
        comments=comments,
        last_view=session.get("last_view", "all"),
        max_text=MAX_TEXT,
    )


# Any technician may comment on any ticket (business rule 17).
@app.route("/ticket/<int:ticket_id>/comment", methods=["POST"])
def add_comment(ticket_id):
    technician_id = current_user_id("technician")
    if technician_id is None:
        flash("Rejected: only technicians can add comments.")
        return redirect(url_for("home"))
    comment_text = request.form.get("comment_text", "")
    if len(comment_text) > MAX_TEXT:
        flash(f"Rejected: a comment can have at most {MAX_TEXT} characters.")
        return redirect(url_for("ticket_detail", ticket_id=ticket_id))
    try:
        with get_connection() as conn:
            conn.execute(
                "INSERT INTO comments (ticket_id, technician_id, comment_text) "
                "VALUES (%s, %s, %s)",
                (ticket_id, technician_id, comment_text),
            )
        flash("Comment added.")
    except psycopg.Error as error:
        flash(database_error_message(error))
    return redirect(url_for("ticket_detail", ticket_id=ticket_id))


def render_new_ticket_page(form_data=None, status=200):
    """Show the technician's new-ticket form. After an error, form_data refills it."""
    with get_connection() as conn:
        requesters = conn.execute(
            "SELECT requester_id, first_name || ' ' || last_name "
            "FROM requesters ORDER BY last_name, first_name"
        ).fetchall()
        categories, computers = load_form_choices(conn)
    page = render_template(
        "new_ticket.html",
        requesters=requesters,
        categories=categories,
        computers=computers,
        form_data=form_data,
        max_text=MAX_TEXT,
    )
    return page, status


# Technician page: create a ticket on behalf of a requester
@app.route("/technician/new-ticket")
def technician_new_ticket():
    if current_user_id("technician") is None:
        return redirect(url_for("home"))
    return render_new_ticket_page()


# Requesters create tickets for themselves (id from the session).
# Technicians create a ticket on behalf of a requester (id from the form;
# the foreign key rejects an unknown requester).
@app.route("/create-ticket", methods=["POST"])
def create_ticket_route():
    role = session.get("role")
    if role == "requester":
        requester_id = session["user_id"]
    elif role == "technician":
        requester_id = request.form.get("requester_id", type=int)
    else:
        flash("Rejected: choose a user first.")
        return redirect(url_for("home"))
    # type=int gives None instead of crashing when a value is missing or not a number.
    category_id = request.form.get("category_id", type=int)
    computer_id = request.form.get("computer_id", type=int)   # None means "no computer"
    title = request.form.get("title", "")
    description = request.form.get("description", "")
    location_text = request.form.get("location_text") or None
    priority = request.form.get("priority", "")
    if requester_id is None or category_id is None:
        message = "Rejected: please choose a requester and a category."
    elif not description.strip():
        # The database only checks that a description exists (NOT NULL),
        # not that it contains text, so the app checks for empty text.
        message = "Rejected: please describe the problem."
    elif len(description) > MAX_TEXT:
        message = f"Rejected: the description can have at most {MAX_TEXT} characters."
    else:
        try:
            new_id = create_ticket(requester_id, category_id, computer_id,
                                   title, description, location_text, priority)
        except psycopg.Error as error:
            message = database_error_message(error)
        else:
            flash(f"Ticket {new_id} was created with status Open.")
            if role == "technician":
                # Show the new ticket in the Unassigned list.
                return redirect(url_for("technician_page", view="unassigned"))
            return redirect(url_for("requester_page"))
    # Error: show the same form again with everything the user typed.
    # Nothing is stored in the session cookie, so long texts are not lost.
    flash(message)
    if role == "technician":
        return render_new_ticket_page(request.form, 400)
    return render_requester_page(requester_id, request.form, 400)