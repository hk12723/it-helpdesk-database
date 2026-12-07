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
|