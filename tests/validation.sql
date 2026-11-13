
-- AUCA IT Help Desk Database
-- File: tests/validation.sql
-- PostgreSQL 18
--
-- Run after 01_schema.sql and 02_sample_data.sql.
-- Expected errors are handled inside DO blocks.
-- No test changes are permanently saved.

BEGIN;

-- ==========================================
-- TEST 1: Duplicate requester email
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO requesters
            (first_name, last_name, email, requester_role)
        SELECT
            'Test', 'Duplicate', email, 'Student'
        FROM requesters
        WHERE requester_id = 1;

        RAISE EXCEPTION 'TEST 1 FAILED: Duplicate email accepted';
    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'TEST 1 PASSED: Duplicate email rejected';
    END;
END $$;


-- ==========================================
-- TEST 2: Invalid requester role
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO requesters
            (first_name, last_name, email, requester_role)
        VALUES
            ('Test', 'Role', 'testrole@example.com', 'Visitor');

        RAISE EXCEPTION 'TEST 2 FAILED: Invalid role accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 2 PASSED: Invalid role rejected';
    END;
END $$;


-- ==========================================
-- TEST 3: Invalid ticket priority
-- ==========================================

DO $$
BEGIN
    BEGIN
        UPDATE tickets
        SET priority = 'Critical'
        WHERE ticket_id = 14;

        RAISE EXCEPTION 'TEST 3 FAILED: Invalid priority accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 3 PASSED: Invalid priority rejected';
    END;
END $$;


-- ==========================================
-- TEST 4: Nonexistent requester
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO tickets
            (requester_id, category_id,
             title, description, priority, status)
        VALUES
            (999999, 1, 'Invalid requester',
             'Foreign key test', 'Low', 'Open');

        RAISE EXCEPTION 'TEST 4 FAILED: Invalid FK accepted';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'TEST 4 PASSED: Invalid FK rejected';
    END;
END $$;


-- ==========================================
-- TEST 5: Resolved without resolved_at
-- ==========================================

DO $$
BEGIN
    BEGIN
        UPDATE tickets
        SET status = 'Resolved',
            resolved_at = NULL
        WHERE ticket_id = 14;

        RAISE EXCEPTION 'TEST 5 FAILED: Missing timestamp accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 5 PASSED: Missing timestamp rejected';
    END;
END $$;


-- ==========================================
-- TEST 6: Resolution before creation
-- ==========================================

DO $$
BEGIN
    BEGIN
        UPDATE tickets
        SET status = 'Resolved',
            resolved_at = created_at - INTERVAL '1 day'
        WHERE ticket_id = 14;

        RAISE EXCEPTION 'TEST 6 FAILED: Invalid timestamp accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 6 PASSED: Invalid timestamp rejected';
    END;
END $$;


-- ==========================================
-- TEST 7: In Progress without technician
-- ==========================================

DO $$
BEGIN
    BEGIN
        UPDATE tickets
        SET assigned_technician_id = NULL
        WHERE ticket_id = 14;

        RAISE EXCEPTION 'TEST 7 FAILED: Missing technician accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 7 PASSED: Missing technician rejected';
    END;
END $$;


-- ==========================================
-- TEST 8: Empty ticket title
-- ==========================================

DO $$
BEGIN
    BEGIN
        UPDATE tickets
        SET title = '   '
        WHERE ticket_id = 14;

        RAISE EXCEPTION 'TEST 8 FAILED: Blank title accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 8 PASSED: Blank title rejected';
    END;
END $$;


-- ==========================================
-- TEST 9: Comment for nonexistent ticket
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO comments
            (ticket_id, technician_id, comment_text)
        VALUES
            (999999, 1, 'Invalid ticket reference');

        RAISE EXCEPTION 'TEST 9 FAILED: Invalid comment FK accepted';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'TEST 9 PASSED: Invalid comment FK rejected';
    END;
END $$;


-- ==========================================
-- TEST 10: Invalid history status
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO ticket_status_history
            (ticket_id, old_status, new_status, changed_by)
        VALUES
            (14, 'In Progress', 'Unknown', 1);

        RAISE EXCEPTION 'TEST 10 FAILED: Invalid history status accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TEST 10 PASSED: Invalid history status rejected';
    END;
END $$;


-- ==========================================
-- TEST 11: Ticket status/history consistency
-- ==========================================

-- Expected: zero inconsistent tickets.
-- Compare each ticket with its latest history entry.

SELECT
    t.ticket_id,
    t.status AS current_status,
    h.new_status AS latest_history_status
FROM tickets AS t
LEFT JOIN LATERAL (
    SELECT new_status
    FROM ticket_status_history
    WHERE ticket_id = t.ticket_id
    ORDER BY changed_at DESC, history_id DESC
    LIMIT 1
) AS h ON TRUE
WHERE h.new_status IS DISTINCT FROM t.status;


-- ==========================================
-- TEST 12: Orphaned ticket references
-- ==========================================

-- Expected: zero rows.

SELECT t.ticket_id
FROM tickets AS t
LEFT JOIN requesters AS r
    ON t.requester_id = r.requester_id
LEFT JOIN categories AS c
    ON t.category_id = c.category_id
LEFT JOIN technicians AS tech
    ON t.assigned_technician_id = tech.technician_id
LEFT JOIN computers AS comp
    ON t.computer_id = comp.computer_id
WHERE r.requester_id IS NULL
   OR c.category_id IS NULL
   OR (
       t.assigned_technician_id IS NOT NULL
       AND tech.technician_id IS NULL
   )
   OR (
       t.computer_id IS NOT NULL
       AND comp.computer_id IS NULL
   );


-- Final rollback guarantees that any successful
-- temporary writes are not committed.

ROLLBACK;
