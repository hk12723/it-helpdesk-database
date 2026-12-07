# IT Help Desk Demo App

A small local Flask application used to present the `it_helpdesk` database
design during the project defense. It is a demonstration, not a production
system: it runs only on the local machine, with demo accounts and the Flask
development server.

## What it shows

- **Login page.** Each requester and technician logs in with their email and
  a demo password. **Log out** is at the bottom of the sidebar.
- **Requester page.** A form that creates a new ticket, and a list of the
  requester's own tickets.
- **Technician page.** All tickets, with three tabs: *All tickets*,
  *Assigned to me* and *Unassigned*. Buttons change the status:
  *Take ticket* (Open and unassigned -> In Progress), *Start work*
  (Open -> In Progress) and *Change to* Resolved. *Change to* also offers
  Open on purpose, so the database trigger can be shown rejecting a
  backwards status change.
- **New ticket (technicians).** A technician creates a ticket on behalf of
  a requester, for example after a phone call.
- **Ticket details.** Description, location, computer, status history and
  comments. Technicians can change the status and add comments here.
  Requesters can open only their own tickets.

All business rules (allowed status transitions, required technician,
active computer check) are enforced by the **database**: constraints and
triggers from `sql/01_schema.sql`. The app only shows the result, or the
database's error message in plain words.

## Security design

**Database access**

- The app uses its own database, `it_helpdesk_demo`, so testing never changes
  the main `it_helpdesk` database.
- It connects as the limited role `demo_app`, not as `postgres`
  (see `sql/12_demo_app_role.sql`).
- SQL statements use parameters (`%s`), not string concatenation, so user
  input cannot change the SQL (protection against SQL injection).
- The database password is read from the environment variable
  `DEMO_DB_PASSWORD`, not stored in the code.

**Login** (`sql/14_demo_accounts.sql`, `check_login()` in `db.py`)

- Passwords are stored only as **bcrypt hashes** (pgcrypto
  `crypt(password, gen_salt('bf', 10))`). Each hash has its own random salt.
- The password is checked **in SQL**: `password_hash = crypt(typed_password,
  password_hash)`. `crypt()` reads the salt from the stored hash, so the
  same password gives the same hash.
- `demo_app` has only `SELECT` on `app_accounts`. The app cannot create
  accounts or change passwords.
- Every failed login gets the same message, *wrong email or password*.
  An unknown email still runs one bcrypt hash, so the response time does not
  reveal which emails have accounts.
- After login, the user's role and id are kept in the session cookie, which
  Flask signs so the browser cannot change it. Pages take the user's identity
  from the session, never from form fields.
- The session is cleared at login and at logout. Log out is a POST form,
  and the cookie is `HttpOnly` and `SameSite=Lax`.

**Pages**

- A requester gets the same answer for "not your ticket" and "ticket does not
  exist", so ticket numbers cannot be used to look at other people's tickets.
- *Take ticket* uses one conditional `UPDATE ... RETURNING`, so two
  technicians clicking at the same time cannot both take the same ticket.
- Messages are shown with `flash()` (stored in the session), not in the URL.
- Security headers: `X-Frame-Options: DENY` (clickjacking),
  `X-Content-Type-Options: nosniff` and a Content Security Policy that loads
  only this app's own files.

## Demo accounts

All emails end with `@example.com`. The full list is also in the header of
`sql/14_demo_accounts.sql`.

| Requester | Password | Technician | Password |
|---|---|---|---|
| alex.morgan | Blue-River-42 | m.scott | Mountain-Tea-71 |
| emma.wilson | Green-Hill-17 | s.connor | Desert-Wind-29 |
| daniel.brown | Red-Apple-35 | d.miller | Forest-Path-56 |
| sophia.taylor | Gold-Star-28 | a.kim | Ocean-Wave-83 |
| james.anderson | Silver-Lake-61 | | |
| olivia.thomas | Purple-Rain-73 | | |
| noah.jackson | Orange-Moon-19 | | |
| mia.white | White-Cloud-54 | | |
| liam.harris | Black-Cat-86 | | |
| ava.martin | Pink-Rose-23 | | |
| ethan.clark | Brown-Bear-47 | | |
| isabella.lewis | Yellow-Sun-92 | | |
| lucas.walker | Grey-Wolf-38 | | |
| amelia.hall | Green-Leaf-65 | | |
| henry.allen | Blue-Bird-14 | | |

These passwords are fictional and public on purpose (this is a demo).
Never reuse them anywhere.

## Requirements

- Windows with PowerShell
- PostgreSQL 18 running on `localhost:5432` (pgcrypto is included)
- Python 3.13

## Setup (one time)

Run from the project root folder. Each command asks for the `postgres`
password.

1. Create the demo database and load the schema, sample data, role and
   demo accounts, **in this order** (`14` needs the `demo_app` role from `12`):

   ```powershell
   & "C:\Program Files\PostgreSQL\18\bin\createdb.exe" -h localhost -U postgres it_helpdesk_demo
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/01_schema.sql
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/02_sample_data.sql
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/12_demo_app_role.sql
   & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -f sql/14_demo_accounts.sql
   ```

   The last script ends with one row: `19 | 15 | 4 | t`
   (19 accounts: 15 requesters and 4 technicians, all bcrypt hashes).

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

Open http://127.0.0.1:5000 in a browser and log in with a demo account.
Stop the server with **Ctrl+C**.

To be logged in as two users at the same time (for example a requester and
a technician), use a normal window and a private (Incognito) window.

## Starting again with clean data

Testing changes the tickets in `it_helpdesk_demo`. To start again, delete the
demo database and repeat setup step 1. **Check the name: never use
`it_helpdesk` here**, because `dropdb` deletes a database.

```powershell
& "C:\Program Files\PostgreSQL\18\bin\dropdb.exe" -h localhost -U postgres --force it_helpdesk_demo
```

## Preparing the retired-computer demo

The sample data has no retired computer. To show the trigger that rejects
new tickets for a retired computer, retire one first (as `postgres`):

```powershell
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -U postgres -d it_helpdesk_demo -c "UPDATE computers SET retired_at = now() WHERE computer_id = 10;"
```

Computer `110-01` then appears as *(retired)* in the ticket form. Retired
computers stay in the list on purpose, so the database rejection can be shown.

## Troubleshooting

- `KeyError: 'DEMO_DB_PASSWORD'`: the variable is not set in this
  PowerShell window. Set it again before starting the app.
- `'.\.venv\Scripts\python.exe' is not recognized`: you are not in the
  `demo-app` folder. Run `cd demo-app` first.
- *Wrong email or password* for a demo account: check the password in the
  table above (passwords are case-sensitive).
- `relation "app_accounts" does not exist`: `sql/14_demo_accounts.sql` was not
  run on `it_helpdesk_demo`.
- `role "demo_app" does not exist` when running `14`: run
  `sql/12_demo_app_role.sql` first, then `sql/14_demo_accounts.sql` again.
- Everyone is logged out after a restart: expected. The app makes a new
  secret key each time it starts.

## Limitations

- **Demo passwords are public.** They are written in `sql/14_demo_accounts.sql`
  so the script can create the hashes. A real university system would not
  store passwords; users would sign in with their university account
  (single sign-on).
- No HTTPS, no limit on login attempts (no lockout), and no password reset.
- No CSRF tokens. `SameSite=Lax` cookies give only partial protection.
- `demo_app` can read the password hashes. A stricter design would check
  passwords in a `SECURITY DEFINER` function, so the app never sees them.
- "My tickets" is filtered by the app (`WHERE requester_id = ...`), not by the
  database. Row-Level Security would be a future improvement.
- The database does not record who entered a ticket (a technician may create
  one on behalf of a requester), and reassignments are not recorded.
- `demo_app` has `UPDATE (location_text)` on `computers` only because the
  validation trigger uses `SELECT ... FOR SHARE`. The app never changes it.
- Development server only (Flask's built-in server). It shows its Werkzeug
  version in the `Server` response header.