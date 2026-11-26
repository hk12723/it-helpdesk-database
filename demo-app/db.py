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