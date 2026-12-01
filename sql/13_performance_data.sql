-- AUCA IT Help Desk Database
-- File: sql/13_performance_data.sql
-- PostgreSQL 18
--
-- Adds 100,000 synthetic tickets for the indexing test.
-- Run ONLY on it_helpdesk_perf, never on it_helpdesk.

\set ON_ERROR_STOP on

BEGIN;

-- Safety check: stop if connected to the wrong database.
DO $$
BEGIN
    IF current_database() <> 'it_helpdesk_perf' THEN
        RAISE EXCEPTION 'Wrong database: %. Run this only on it_helpdesk_perf.',
            current_database();
    END IF;
END;
$$;

-- New tickets start as Open (column default), so the triggers accept them.
-- Only every 50th ticket gets a technician, so one technician's tickets
-- are a small part of the table (about 0.5%).
INSERT INTO tickets (
    requester_id,
    category_id,
    assigned_technician_id,
    title,
    description,
    priority,
    created_at
)
SELECT
    (g % 15) + 1,
    (g % 5) + 1,
    CASE WHEN g % 50 = 0 THEN (g / 50 % 4) + 1 END,
    'Generated ticket ' || g,
    'Synthetic ticket for the indexing test.',
    (ARRAY['Low', 'Medium', 'High'])[(g % 3) + 1],
    CURRENT_TIMESTAMP - (g % 730) * INTERVAL '1 day'
FROM generate_series(1, 100000) AS g;

COMMIT;

-- Update the planner's statistics after the large insert.
ANALYZE tickets;

-- Check the result.
SELECT COUNT(*) AS total_tickets FROM tickets;

SELECT assigned_technician_id, COUNT(*) AS tickets
FROM tickets
GROUP BY assigned_technician_id
ORDER BY assigned_technician_id;