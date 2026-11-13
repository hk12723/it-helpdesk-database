
-- AUCA IT Help Desk Database
-- 04_advanced_queries.sql
-- PostgreSQL 18

-- ==========================================
-- Q1. Ticket details using multiple JOINs
-- ==========================================
-- Show the requester, category, technician,
-- priority and current status for each ticket.

SELECT
    t.ticket_id,
    t.title,
    r.first_name || ' ' || r.last_name AS requester,
    c.category_name,
    tech.first_name || ' ' || tech.last_name AS technician,
    t.priority,
    t.status
FROM tickets AS t
JOIN requesters AS r
    ON t.requester_id = r.requester_id
JOIN categories AS c
    ON t.category_id = c.category_id
LEFT JOIN technicians AS tech
    ON t.assigned_technician_id = tech.technician_id
ORDER BY t.ticket_id;


-- ==========================================
-- Q2. Technician workload using a CTE
-- ==========================================
-- Count unresolved tickets assigned to each
-- technician, including technicians with zero.

WITH technician_workload AS (
    SELECT
        tech.technician_id,
        tech.first_name,
        tech.last_name,
        COUNT(t.ticket_id) FILTER (
            WHERE t.status <> 'Resolved'
        ) AS unresolved_tickets
    FROM technicians AS tech
    LEFT JOIN tickets AS t
        ON tech.technician_id = t.assigned_technician_id
    GROUP BY
        tech.technician_id,
        tech.first_name,
        tech.last_name
)
SELECT *
FROM technician_workload
ORDER BY unresolved_tickets DESC, technician_id;


-- ==========================================
-- Q3. Categories with many unresolved tickets
-- ==========================================
-- Find categories with at least 3 unresolved tickets.

SELECT
    c.category_name,
    COUNT(t.ticket_id) AS unresolved_count
FROM categories AS c
JOIN tickets AS t
    ON c.category_id = t.category_id
WHERE t.status <> 'Resolved'
GROUP BY c.category_id, c.category_name
HAVING COUNT(t.ticket_id) >= 3
ORDER BY unresolved_count DESC, c.category_name;


-- ==========================================
-- Q4. Technicians without assigned tickets
-- ==========================================
-- Demonstrate a correlated NOT EXISTS subquery.

SELECT
    tech.technician_id,
    tech.first_name,
    tech.last_name
FROM technicians AS tech
WHERE NOT EXISTS (
    SELECT 1
    FROM tickets AS t
    WHERE t.assigned_technician_id = tech.technician_id
);


-- ==========================================
-- Q5. Requesters submitting more than average
-- ==========================================
-- Compare each requester's ticket count against
-- the average count across all requesters.

WITH requester_counts AS (
    SELECT
        r.requester_id,
        r.first_name,
        r.last_name,
        COUNT(t.ticket_id) AS ticket_count
    FROM requesters AS r
    LEFT JOIN tickets AS t
        ON r.requester_id = t.requester_id
    GROUP BY
        r.requester_id,
        r.first_name,
        r.last_name
)
SELECT
    requester_id,
    first_name,
    last_name,
    ticket_count
FROM requester_counts
WHERE ticket_count > (
    SELECT AVG(ticket_count)
    FROM requester_counts
)
ORDER BY ticket_count DESC, requester_id;


-- ==========================================
-- Q6. Computers with repeated incidents
-- ==========================================
-- Identify computers with at least 2 tickets.
-- Useful for maintenance or replacement decisions.

SELECT
    comp.computer_id,
    comp.computer_code,
    comp.room_code,
    COUNT(t.ticket_id) AS incident_count,
    COUNT(t.ticket_id) FILTER (
        WHERE t.status <> 'Resolved'
    ) AS unresolved_incidents
FROM computers AS comp
JOIN tickets AS t
    ON comp.computer_id = t.computer_id
GROUP BY
    comp.computer_id,
    comp.computer_code,
    comp.room_code
HAVING COUNT(t.ticket_id) >= 2
ORDER BY incident_count DESC, comp.computer_id;
