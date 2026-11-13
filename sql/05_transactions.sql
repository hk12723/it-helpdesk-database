
-- AUCA IT Help Desk Database
-- 05_transactions.sql
-- Demonstrates COMMIT, ROLLBACK and SAVEPOINT.
--
-- Run on the original sample dataset.
-- COMMIT demonstration changes ticket 13.
-- Other demonstrations leave no permanent changes.

-- ==========================================
-- PART 1: CHECK INITIAL TICKET STATUS
-- ==========================================

SELECT
    ticket_id,
    assigned_technician_id,
    status,
    resolved_at
FROM tickets
WHERE ticket_id = 13;


-- ==========================================
-- PART 2: SUCCESSFUL TRANSACTION (COMMIT)
-- ==========================================
-- Resolve ticket 13 and record its status change.
-- Both writes belong to one atomic transaction.

BEGIN;

-- Lock the ticket until the transaction ends.
SELECT ticket_id, status
FROM tickets
WHERE ticket_id = 13
FOR UPDATE;

-- Update only if ticket 13 is still In Progress.
WITH updated_ticket AS (
    UPDATE tickets
    SET status = 'Resolved',
        resolved_at = GREATEST(
            CURRENT_TIMESTAMP,
            created_at
        )
    WHERE ticket_id = 13
      AND status = 'In Progress'
      AND assigned_technician_id IS NOT NULL
    RETURNING
        ticket_id,
        assigned_technician_id,
        resolved_at
)
INSERT INTO ticket_status_history
(ticket_id, old_status, new_status, changed_by, changed_at)
SELECT
    ticket_id,
    'In Progress',
    'Resolved',
    assigned_technician_id,
    resolved_at
FROM updated_ticket;

COMMIT;

-- Verify the committed ticket status.
SELECT
    ticket_id,
    status,
    resolved_at
FROM tickets
WHERE ticket_id = 13;

-- Verify its history.
SELECT
    history_id,
    old_status,
    new_status,
    changed_by,
    changed_at
FROM ticket_status_history
WHERE ticket_id = 13
ORDER BY changed_at, history_id;


-- ==========================================
-- PART 3: ROLLBACK DEMONSTRATION
-- ==========================================
-- Temporarily resolve ticket 14.
-- Then undo both modifications.

BEGIN;

WITH updated_ticket AS (
    UPDATE tickets
    SET status = 'Resolved',
        resolved_at = GREATEST(
            CURRENT_TIMESTAMP,
            created_at
        )
    WHERE ticket_id = 14
      AND status = 'In Progress'
    RETURNING
        ticket_id,
        assigned_technician_id,
        resolved_at
)
INSERT INTO ticket_status_history
(ticket_id, old_status, new_status, changed_by, changed_at)
SELECT
    ticket_id,
    'In Progress',
    'Resolved',
    assigned_technician_id,
    resolved_at
FROM updated_ticket;

-- Show changes inside the transaction.
SELECT ticket_id, status
FROM tickets
WHERE ticket_id = 14;

-- Undo the entire transaction.
ROLLBACK;

-- Verify ticket 14 remains In Progress.
SELECT ticket_id, status, resolved_at
FROM tickets
WHERE ticket_id = 14;

-- Verify no Resolved history entry was saved.
SELECT history_id, old_status, new_status
FROM ticket_status_history
WHERE ticket_id = 14
ORDER BY history_id;


-- ==========================================
-- PART 4: SAVEPOINT DEMONSTRATION
-- ==========================================
-- A SAVEPOINT allows partial rollback.

BEGIN;

-- Make an initial temporary change.
UPDATE tickets
SET priority = 'High'
WHERE ticket_id = 15;

SAVEPOINT priority_checkpoint;

-- A second temporary change.
UPDATE tickets
SET priority = 'Low'
WHERE ticket_id = 15;

-- Undo only the second change.
ROLLBACK TO SAVEPOINT priority_checkpoint;

-- Priority should be High inside transaction.
SELECT ticket_id, priority
FROM tickets
WHERE ticket_id = 15;

-- Undo the first change too.
ROLLBACK;

-- Final priority should be unchanged (Medium).
SELECT ticket_id, priority
FROM tickets
WHERE ticket_id = 15;
