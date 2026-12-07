-- AUCA IT Help Desk Database
-- File: sql/14_demo_accounts.sql
-- PostgreSQL 18
--
-- Login accounts for the Flask demo app (demo-app/).
-- Run ONLY on the DEMO database (it_helpdesk_demo), as postgres,
-- after 01_schema.sql, 02_sample_data.sql and 12_demo_app_role.sql.
-- The core schema (01_schema.sql) does not change.
--
-- Passwords are stored as bcrypt hashes made by pgcrypto, never as plain text.
-- HONEST LIMIT: the demo passwords are written below in plain text so that the
-- script can create the hashes. Anyone who reads this file knows them.
-- They are fictional, for a local demo only. A real university system would
-- not store passwords at all; users would sign in through the university's
-- single sign-on (SSO).
--
-- The script can be run again: it drops and recreates app_accounts.
-- app_accounts holds only demo data that this script creates.
--
-- Demo accounts (email -> password):
--   Requesters                          Technicians
--   alex.morgan@example.com    Blue-River-42     m.scott@example.com   Mountain-Tea-71
--   emma.wilson@example.com    Green-Hill-17     s.connor@example.com  Desert-Wind-29
--   daniel.brown@example.com   Red-Apple-35      d.miller@example.com  Forest-Path-56
--   sophia.taylor@example.com  Gold-Star-28      a.kim@example.com     Ocean-Wave-83
--   james.anderson@example.com Silver-Lake-61
--   olivia.thomas@example.com  Purple-Rain-73
--   noah.jackson@example.com   Orange-Moon-19
--   mia.white@example.com      White-Cloud-54
--   liam.harris@example.com    Black-Cat-86
--   ava.martin@example.com     Pink-Rose-23
--   ethan.clark@example.com    Brown-Bear-47
--   isabella.lewis@example.com Yellow-Sun-92
--   lucas.walker@example.com   Grey-Wolf-38
--   amelia.hall@example.com    Green-Leaf-65
--   henry.allen@example.com    Blue-Bird-14

\set ON_ERROR_STOP on

-- Guard: stop if this is not the demo database.
DO $$
BEGIN
    IF current_database() <> 'it_helpdesk_demo' THEN
        RAISE EXCEPTION 'Run this script only on it_helpdesk_demo (connected to %).',
            current_database();
    END IF;
END;
$$;

-- pgcrypto gives crypt() and gen_salt() for bcrypt password hashes.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

BEGIN;

DROP TABLE IF EXISTS app_accounts;

-- One row = one demo login.
-- Each account belongs to exactly one requester OR exactly one technician.
CREATE TABLE app_accounts (
    account_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    requester_id  INTEGER UNIQUE REFERENCES requesters (requester_id),
    technician_id INTEGER UNIQUE REFERENCES technicians (technician_id),
    password_hash TEXT NOT NULL,
    -- Exactly one of the two links must be filled in.
    CONSTRAINT chk_account_owner
        CHECK (num_nonnulls(requester_id, technician_id) = 1)
);

-- gen_salt('bf', 10) makes a new random salt for every password and sets the
-- bcrypt cost to 10 (each check takes some time, which slows down guessing).
-- The login email is NOT copied here: it stays in requesters/technicians,
-- so there is only one place to change it (no redundancy).
INSERT INTO app_accounts (requester_id, password_hash)
SELECT r.requester_id, crypt(v.password, gen_salt('bf', 10))
FROM (VALUES
    ('alex.morgan@example.com',    'Blue-River-42'),
    ('emma.wilson@example.com',    'Green-Hill-17'),
    ('daniel.brown@example.com',   'Red-Apple-35'),
    ('sophia.taylor@example.com',  'Gold-Star-28'),
    ('james.anderson@example.com', 'Silver-Lake-61'),
    ('olivia.thomas@example.com',  'Purple-Rain-73'),
    ('noah.jackson@example.com',   'Orange-Moon-19'),
    ('mia.white@example.com',      'White-Cloud-54'),
    ('liam.harris@example.com',    'Black-Cat-86'),
    ('ava.martin@example.com',     'Pink-Rose-23'),
    ('ethan.clark@example.com',    'Brown-Bear-47'),
    ('isabella.lewis@example.com', 'Yellow-Sun-92'),
    ('lucas.walker@example.com',   'Grey-Wolf-38'),
    ('amelia.hall@example.com',    'Green-Leaf-65'),
    ('henry.allen@example.com',    'Blue-Bird-14')
) AS v (email, password)
JOIN requesters AS r ON r.email = v.email;

INSERT INTO app_accounts (technician_id, password_hash)
SELECT t.technician_id, crypt(v.password, gen_salt('bf', 10))
FROM (VALUES
    ('m.scott@example.com',  'Mountain-Tea-71'),
    ('s.connor@example.com', 'Desert-Wind-29'),
    ('d.miller@example.com', 'Forest-Path-56'),
    ('a.kim@example.com',    'Ocean-Wave-83')
) AS v (email, password)
JOIN technicians AS t ON t.email = v.email;

-- A wrong email above would be skipped silently by the JOIN,
-- so check that every demo user got an account.
DO $$
DECLARE
    n_req  INTEGER;
    n_tech INTEGER;
BEGIN
    SELECT count(requester_id), count(technician_id)
    INTO n_req, n_tech
    FROM app_accounts;
    IF n_req <> 15 OR n_tech <> 4 THEN
        RAISE EXCEPTION 'Expected 15 requester and 4 technician accounts, got % and %.',
            n_req, n_tech;
    END IF;
END;
$$;

-- The demo app may only READ accounts, to check a password.
-- It cannot add accounts or change passwords.
GRANT SELECT ON app_accounts TO demo_app;

COMMIT;

-- Result check: 19 rows, every hash starts with $2a$10$ (bcrypt, cost 10).
SELECT count(*)                        AS accounts,
       count(requester_id)             AS requester_accounts,
       count(technician_id)            AS technician_accounts,
       bool_and(password_hash LIKE '$2a$10$%') AS all_bcrypt
FROM app_accounts;