-- AUCA IT Help Desk Database
-- File: sql/11_import_export.sql
-- PostgreSQL 18
--
-- Export a report to CSV and import it into a new table.
-- Run with psql on a test database. Output file: exports/ticket_status_report.csv

-- PART A: export tickets per status.
\copy (SELECT status, COUNT(*) AS ticket_count FROM tickets GROUP BY status ORDER BY status) TO 'exports/ticket_status_report.csv' WITH (FORMAT csv, HEADER)

-- PART B: import the CSV into a new table.
DROP TABLE IF EXISTS imported_status_report;

CREATE TABLE imported_status_report (
    status       VARCHAR(20) NOT NULL,
    ticket_count INTEGER     NOT NULL
);

\copy imported_status_report FROM 'exports/ticket_status_report.csv' WITH (FORMAT csv, HEADER)

-- PART C: check the imported rows.
SELECT * FROM imported_status_report ORDER BY status;