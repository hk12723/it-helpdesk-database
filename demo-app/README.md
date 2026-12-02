# IT Help Desk Demo App

A small local Flask application used to present the `it_helpdesk` database
design during the project defense. It is a demonstration, not a production
system: there is no user login, and it runs only on the local machine.

## What it shows

- A table of all tickets with status, priority and requester.
- A requester form that creates a new ticket.
- A technician form that changes a ticket's status.

All business rules (allowed status transitions, required technician,
active computer check) are enforced by the **database**: constraints and
triggers from `sql/01_schema.sql`. The app only displays the result or the
database error message.

## Security design

- The app uses its own database, `it_helpdesk_demo`, so testing never changes
  the main `it_helpdesk` database.
- It connects as the limited role `demo_app`, not as `postgres`
  (see `sql/12_demo_app_role.sql`).
- SQL statements use parameters (`%s`), not string concatenation, so user
  input cannot change the SQL (protection against SQL injection).
- The password is read from the environment variable `DEMO_DB_PASSWORD`,
  not stored in the code.

## Requirements

- Windows with PowerShell
- PostgreSQL 18 running on `localhost:5432`
- Python 3.13

## Setup (one time)

Run from the project root folder.

1. Create the demo database and load the schema, sample data and role:

   ```powershell
   & "C:\Program Files\PostgreSQL\18\bin\createdb.exe" -h localhost -U postgres it_helpdesk_demo
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/01_schema.sql
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/02_sample_data.sql
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/12_demo_app_role.sql
   ```

2. Create the Python environment and install the packages:

   ```powershell
   cd demo-app
   python -m venv .venv
   .\.venv\Scripts\python.exe -m pip install -r requirements.txt
   ```

## Run

From the `demo-app` folder:

```powershell
$env:DEMO_DB_PASSWORD = "<password from sql/12_demo_app_role.sql>"
.\.venv\Scripts\python.exe -m flask --app app run
```

Open http://127.0.0.1:5000 in a browser. Stop the server with **Ctrl+C**.

## Troubleshooting

- `KeyError: 'DEMO_DB_PASSWORD'`: the variable is not set in this
  PowerShell window. Set it again before starting the app.
- `'.\.venv\Scripts\python.exe' is not recognized`: you are not in the
  `demo-app` folder. Run `cd demo-app` first.

## Limitations

- No login: anyone using the page can act as any requester or technician.
- `demo_app` has `UPDATE (location_text)` on `computers` only because the
  validation trigger uses `SELECT ... FOR SHARE`. The app never changes it.
- Development server only (Flask's built-in server).