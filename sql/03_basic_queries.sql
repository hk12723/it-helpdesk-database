
-- AUCA IT Help Desk
-- 03_basic_queries.sql

-- Q1: Display all tickets, newest first.
SELECT *
FROM tickets
ORDER BY created_at DESC;


-- Q2: Find all Open tickets.
SELECT ticket_id, title, priority, status
FROM tickets
WHERE status = 'Open'
ORDER BY ticket_id;


-- Q3: Find unresolved High-priority tickets.
SELECT ticket_id, title, priority, status
FROM tickets
WHERE priority = 'High'
  AND status <> 'Resolved'
ORDER BY ticket_id;


-- Q4: Find tickets without an assigned technician.
SELECT ticket_id, title, status
FROM tickets
WHERE assigned_technician_id IS NULL;


-- Q5: Find tickets created during October 2026.
SELECT ticket_id, title, created_at
FROM tickets
WHERE created_at >= '2026-10-01'
  AND created_at < '2026-11-01'
ORDER BY created_at;


-- Q6: Search ticket titles for 'computer'.
SELECT ticket_id, title
FROM tickets
WHERE title ILIKE '%computer%';


-- Q7: Count tickets by status.
SELECT status, COUNT(*) AS total_tickets
FROM tickets
GROUP BY status
ORDER BY status;


-- Q8: Calculate average resolution time in hours.
SELECT ROUND(
    AVG(
        EXTRACT(EPOCH FROM (resolved_at - created_at))
        / 3600
    )::NUMERIC,
    2
) AS avg_resolution_hours
FROM tickets
WHERE status = 'Resolved';
