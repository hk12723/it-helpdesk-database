from flask import Flask, render_template

from db import get_connection

app = Flask(__name__)


@app.route("/")
def ticket_list():
    with get_connection() as conn:
        rows = conn.execute(
            """
            SELECT t.ticket_id, t.title, t.status, t.priority,
                   r.first_name || ' ' || r.last_name AS requester
            FROM tickets AS t
            JOIN requesters AS r ON r.requester_id = t.requester_id
            ORDER BY t.ticket_id
            """
        ).fetchall()
    return render_template("tickets.html", tickets=rows)