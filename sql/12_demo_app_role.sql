-- AUCA IT Help Desk Database
-- File: sql/12_demo_app_role.sql
-- PostgreSQL 18
--
-- Limited account for the demo application.
-- Run on the DEMO database (it_helpdesk_demo) after 01_schema.sql and 02_sample_data.sql.
-- The password is for a local test only.

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'demo_app') THEN
        CREATE ROLE demo_app LOGIN PASSWORD 'demo_only_change_me';
    END IF;
END;
$$;

GRANT SELECT ON requesters, technicians, categories, computers, tickets,
                comments, ticket_status_history TO demo_app;
GRANT INSERT ON tickets, comments TO demo_app;
GRANT UPDATE (status, resolved_at, assigned_technician_id) ON tickets TO demo_app;

-- Needed because trg_validate_ticket_computer locks the computer row (FOR SHARE),
-- and FOR SHARE requires UPDATE permission on at least one column.
-- Side effect: this role could change computers.location_text. The demo app never does.
GRANT UPDATE (location_text) ON computers TO demo_app;

-- Needed because the status trigger writes history rows with the caller's rights.
GRANT INSERT ON ticket_status_history TO demo_app;

GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO demo_app;

-- No DELETE and no access to change other tables.