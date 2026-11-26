-- AUCA IT Help Desk Database
-- File: sql/09_sql_injection_demo.sql
-- PostgreSQL 18
--
-- SQL injection demonstration. Run ONLY on a disposable test database
-- (for example it_helpdesk_injection), never on it_helpdesk.
-- Prerequisite: sql/01_schema.sql and sql/02_sample_data.sql already loaded.
-- All data is fictional.

-- ==========================================
-- PART 1: VULNERABLE FUNCTION
-- ==========================================
-- The user's text is joined directly into the SQL command (|| p_title ||).

CREATE OR REPLACE FUNCTION search_tickets_unsafe(p_title TEXT)
RETURNS TABLE (ticket_id INTEGER, title VARCHAR, status VARCHAR)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY EXECUTE
        'SELECT ticket_id, title, status FROM tickets WHERE title ILIKE ''%'
        || p_title || '%''';
END;
$$;

-- ==========================================
-- PART 2: ATTACKS ON THE VULNERABLE FUNCTION
-- ==========================================

-- Normal use: 4 printer tickets.
SELECT * FROM search_tickets_unsafe('printer');

-- Attack 1: always-true condition. Returns all 30 tickets.
SELECT * FROM search_tickets_unsafe('zzz'' OR 1=1 --');

-- Attack 2: UNION. Leaks requester emails and roles (15 rows).
SELECT * FROM search_tickets_unsafe('zzz'' UNION SELECT requester_id, email, requester_role FROM requesters --');

-- ==========================================
-- PART 3: SAFE FUNCTION (PARAMETER)
-- ==========================================
-- The user's text is passed as a parameter ($1 and USING), so it is data, not code.

CREATE OR REPLACE FUNCTION search_tickets_safe(p_title TEXT)
RETURNS TABLE (ticket_id INTEGER, title VARCHAR, status VARCHAR)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY EXECUTE
        'SELECT ticket_id, title, status FROM tickets WHERE title ILIKE $1'
        USING '%' || p_title || '%';
END;
$$;

-- Normal use: 4 rows. Both attacks: 0 rows.
SELECT * FROM search_tickets_safe('printer');
SELECT * FROM search_tickets_safe('zzz'' OR 1=1 --');
SELECT * FROM search_tickets_safe('zzz'' UNION SELECT requester_id, email, requester_role FROM requesters --');

-- ==========================================
-- PART 4: LEAST PRIVILEGE
-- ==========================================
-- Limited account for the application. Test password only.

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'helpdesk_app') THEN
        CREATE ROLE helpdesk_app LOGIN PASSWORD 'demo_only_change_me';
    END IF;
END;
$$;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM helpdesk_app;
GRANT SELECT ON tickets TO helpdesk_app;
GRANT EXECUTE ON FUNCTION search_tickets_unsafe(TEXT) TO helpdesk_app;

SET ROLE helpdesk_app;

-- Still works: the role may read tickets (least privilege limits damage only).
SELECT * FROM search_tickets_unsafe('zzz'' OR 1=1 --');

-- Blocked: expected "permission denied for table requesters".
SELECT * FROM search_tickets_unsafe('zzz'' UNION SELECT requester_id, email, requester_role FROM requesters --');

RESET ROLE;