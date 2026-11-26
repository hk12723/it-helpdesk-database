-- AUCA IT Help Desk Database
-- File: sql/10_data_operations.sql
-- PostgreSQL 18
--
-- Demonstrates DELETE together with ON DELETE RESTRICT.
-- Run on a test database. Both parts end with ROLLBACK, so nothing is saved.

-- PART A: deleting a requester who still has tickets is blocked.
-- Expected: ERROR ... violates foreign key constraint.

BEGIN;

DELETE FROM requesters
WHERE requester_id = (SELECT requester_id FROM tickets LIMIT 1);

ROLLBACK;

-- PART B: deleting a requester with no tickets works.

BEGIN;

INSERT INTO requesters (first_name, last_name, email, requester_role)
VALUES ('Temp', 'Delete', 'temp.delete@example.com', 'Student');

DELETE FROM requesters
WHERE email = 'temp.delete@example.com'
RETURNING requester_id, email;

SELECT COUNT(*) AS rows_left
FROM requesters
WHERE email = 'temp.delete@example.com';

ROLLBACK;