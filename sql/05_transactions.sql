-- AUCA IT Help Desk Database
-- 05_transactions.sql
-- Demonstrates COMMIT, ROLLBACK and SAVEPOINT.
--
-- Status history is written automatically by the trigger
-- trg_ticket_status_changed, so this script never inserts
-- into ticket_status_history by hand.
--
-- Part 2 permanently resolves ticket 13 if it is still
-- In Progress. If ticket 13 is already Resolved, the UPDATE
-- changes 0 rows and nothing is saved.
-- Parts 3 and 4 never leave a permanent change.

-- ==========================================
-- PART 1: CHECK INITIAL STATE
-- ==========================================

SELECT
    ticket_id,
    assigned_technician_id,
    status,
    resolved_at
FROM tickets
WHERE ticket_id = 13;

SELECT COUNT(*) AS history_rows_before
FROM ticket_status_history;


-- ==========================================
-- PART 2: SUCCESSFUL TRANSACTION (COMMIT)
-- ==========================================
-- Resolve ticket 13. The trigger adds the history row
-- inside the same transaction, so both changes are saved
-- together or not at all.

BEGIN;

-- Lock the ticket until the transaction ends.
SELECT ticket_id, status
FROM tickets
WHERE ticket_id = 13
FOR UPDATE;

-- Update only if ticket 13 is still In Progress.
-- Expected: UPDATE 1 on a fresh install, UPDATE 0 if
-- ticket 13 was already resolved.
UPDATE tickets
SET status = 'Resolved',
    resolved_at = GREATEST(CURRENT_TIMESTAMP, created_at)
WHERE ticket_id = 13
  AND status = 'In Progress'
  AND assigned_technician_id IS NOT NULL;

COMMIT;

-- Verify the committed ticket status.
SELECT
    ticket_id,
    status,
    resolved_at
FROM tickets
WHERE ticket_id = 13;

-- Verify its history: one row per status change.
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
-- Temporarily resolve ticket 14. The trigger creates a
-- history row. Then undo both modifications.

BEGIN;

UPDATE tickets
SET status = 'Resolved',
    resolved_at = GREATEST(CURRENT_TIMESTAMP, created_at)
WHERE ticket_id = 14
  AND status = 'In Progress';

-- Inside the transaction: the ticket is Resolved and the
-- trigger has added its history row.
SELECT ticket_id, status
FROM tickets
WHERE ticket_id = 14;

SELECT history_id, old_status, new_status, changed_by
FROM ticket_status_history
WHERE ticket_id = 14
ORDER BY history_id DESC
LIMIT 1;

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

-- Priority should be High inside the transaction.
SELECT ticket_id, priority
FROM tickets
WHERE ticket_id = 15;

-- Undo the first change too.
ROLLBACK;

-- Final priority should be unchanged (Medium).
SELECT ticket_id, priority
FROM tickets
WHERE ticket_id = 15;


-- ==========================================
-- PART 5: FINAL CHECK
-- ==========================================
-- Rolled-back work must leave no extra history rows.
-- Compare with history_rows_before from Part 1:
-- the difference is 1 if ticket 13 was resolved by this
-- run, and 0 if it was already resolved.

SELECT COUNT(*) AS history_rows_after
FROM ticket_status_history;