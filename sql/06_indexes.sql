
-- AUCA IT Help Desk Database
-- File: 06_indexes.sql
-- PostgreSQL 18

-- ==============================================
-- PART 1: CHECK EXISTING INDEXES
-- ==============================================

SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;


-- ==============================================
-- PART 2: QUERY BEFORE INDEX CREATION
-- ==============================================

ANALYZE tickets;

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    ticket_id,
    title,
    status,
    assigned_technician_id
FROM tickets
WHERE assigned_technician_id = 2;


-- ==============================================
-- PART 3: CREATE INDEX ON TECHNICIAN
-- ==============================================

CREATE INDEX IF NOT EXISTS idx_tickets_technician
ON tickets (assigned_technician_id);


-- ==============================================
-- PART 4: QUERY AFTER INDEX CREATION
-- ==============================================

ANALYZE tickets;

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    ticket_id,
    title,
    status,
    assigned_technician_id
FROM tickets
WHERE assigned_technician_id = 2;


-- ==============================================
-- PART 5: CREATE ADDITIONAL USEFUL INDEXES
-- ==============================================

-- Frequently filter tickets by status.
CREATE INDEX IF NOT EXISTS idx_tickets_status
ON tickets (status);

-- Display tickets chronologically.
CREATE INDEX IF NOT EXISTS idx_tickets_created_at
ON tickets (created_at DESC);

-- Analyze incidents involving specific computers.
CREATE INDEX IF NOT EXISTS idx_tickets_computer
ON tickets (computer_id);


-- ==============================================
-- PART 6: VERIFY INDEXES
-- ==============================================

SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'tickets'
ORDER BY indexname;
