# SQL Injection Demonstration

This document shows one SQL injection attack on a deliberately vulnerable
function, and two defenses. All data is fictional. The demonstration runs only in
a disposable test database, `it_helpdesk_injection`, never in `it_helpdesk`.
The script is `sql/09_sql_injection_demo.sql`.

## 1. What SQL injection is

SQL injection happens when an application builds an SQL command by joining text
typed by a user into the command. If the user types SQL code instead of a normal
value, the database runs it as part of the command.

## 2. How the demo is built

The project has no web application, so a PL/pgSQL function simulates the
application's ticket search. The test database is created from `01_schema.sql`
and `02_sample_data.sql`.

## 3. The vulnerable function

`search_tickets_unsafe(p_title)` joins the user's text directly into the query
(`|| p_title ||`). Results observed:

| Input | Rows returned | Meaning |
|---|---|---|
| `printer` | 4 | Normal search |
| `zzz' OR 1=1 --` | 30 | Always-true condition returns every ticket |
| `zzz' UNION SELECT requester_id, email, requester_role FROM requesters --` | 15 | Requester emails and roles leak through a ticket search |

In the attacks, the quote `'` ends the search text early. `OR 1=1` adds a
condition that is always true. `UNION` adds rows from another table. `--` turns
the rest of the original command into a comment.

An earlier attempt, `zzz' OR '1'='1`, returned 0 rows because the leftover `%'`
from the original command made the condition false. The `--` comment fixes that.

## 4. Defense 1: parameterized query

`search_tickets_safe(p_title)` uses a placeholder (`$1`) and passes the text
separately with `USING`. The database treats the input as data, never as code.

| Input | Rows returned |
|---|---|
| `printer` | 4 |
| `zzz' OR 1=1 --` | 0 |
| `zzz' UNION SELECT ... FROM requesters --` | 0 |

The normal search still works, and both attacks return nothing.

## 5. Defense 2: least privilege

The role `helpdesk_app` can only read the `tickets` table. It was used to run the
vulnerable function:

- The `OR 1=1` attack still returned all 30 tickets, because the role may read
  `tickets`.
- The `UNION` attack failed with `permission denied for table requesters`.

Least privilege does not stop the injection. It limits the damage when an
injection succeeds. The role password in the script is for the test database only.

## 6. Limits

- Only the two attacks above were tested. Passing them does not prove that no
  attack works.
- The demo simulates the application inside PostgreSQL. A real web application
  must use parameterized queries for every query, because a vulnerable
  application can leak data even when the tables are well designed.
- The project database `it_helpdesk` is not connected to any application, and
  the vulnerable function exists only in the test database.
- The attacks used the real table and column names from this schema. A real
  attacker would first have to discover them.
- Other threats were not covered, such as stolen passwords, overly powerful
  accounts, unencrypted backups and network access.
- The project stores no university passwords.

## 7. Reproduce

1. Create the test database `it_helpdesk_injection`.
2. Load `sql/01_schema.sql` and `sql/02_sample_data.sql`.
3. Run `sql/09_sql_injection_demo.sql` with `psql`. The final
   `permission denied` error is expected.