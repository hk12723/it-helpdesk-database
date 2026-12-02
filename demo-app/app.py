import os

import psycopg
from flask import Flask, redirect, render_template, request, session, url_for

from db import change_status, create_ticket, get_connection

app = Flask(__name__)
# NEW: signs the session cookie so the browser cannot change it.
# A new random key at each start means everyone chooses a user again
# after a restart. That is acceptable for a local demo.
app.secret_key = os.urandom(32)


# NEW: demo user switcher (not authentication)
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


# NEW
@app.route("/switch-user")
def switch_user():
    session.clear()
    return redirect(url_for("choose_user"))


@app.route("/")
def ticket_list():
    # NEW: nobody chosen yet -> go to the switcher first
    if "role" not in session:
        return redirect(url_for("choose_user"))
    message = request.args.get("message")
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
        reason = error.diag.message_primary or str(error)
        message = f"Rejected by the database: {reason}"
    return redirect(url_for("ticket_list", message=message))


@app.route("/create-ticket", methods=["POST"])
def create_ticket_route():
    requester_id = int(request.form["requester_id"])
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
        reason = error.diag.message_primary or str(error)
        message = f"Rejected by the database: {reason}"
    return redirect(url_for("ticket_list", message=message))