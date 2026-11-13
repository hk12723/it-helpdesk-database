
-- AUCA IT Help Desk Database
-- File: sql/01_schema.sql
-- PostgreSQL 18

BEGIN;

-- 1. REQUESTERS
CREATE TABLE requesters (
    requester_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    requester_role VARCHAR(20) NOT NULL,

    CONSTRAINT chk_requester_role
        CHECK (requester_role IN ('Student', 'Faculty', 'Staff'))
);

-- 2. TECHNICIANS
CREATE TABLE technicians (
    technician_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE
);

-- 3. CATEGORIES
CREATE TABLE categories (
    category_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

-- 4. COMPUTERS
CREATE TABLE computers (
    computer_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_code VARCHAR(30) NOT NULL,
    room_code VARCHAR(20) NOT NULL,
    location_text TEXT,
    retired_at TIMESTAMPTZ
);

-- A computer code cannot belong to two active computers.
-- Historical retired computers remain in the database.
CREATE UNIQUE INDEX uq_active_computer_code
ON computers (computer_code)
WHERE retired_at IS NULL;

-- 5. TICKETS
CREATE TABLE tickets (
    ticket_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    requester_id INTEGER NOT NULL
        REFERENCES requesters(requester_id) ON DELETE RESTRICT,

    category_id INTEGER NOT NULL
        REFERENCES categories(category_id) ON DELETE RESTRICT,

    assigned_technician_id INTEGER
        REFERENCES technicians(technician_id) ON DELETE RESTRICT,

    computer_id INTEGER
        REFERENCES computers(computer_id) ON DELETE RESTRICT,

    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    location_text TEXT,

    priority VARCHAR(10) NOT NULL DEFAULT 'Medium',
    status VARCHAR(20) NOT NULL DEFAULT 'Open',

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMPTZ,

    CONSTRAINT chk_ticket_title
        CHECK (LENGTH(TRIM(title)) > 0),

    CONSTRAINT chk_ticket_priority
        CHECK (priority IN ('Low', 'Medium', 'High')),

    CONSTRAINT chk_ticket_status
        CHECK (status IN ('Open', 'In Progress', 'Resolved')),

    CONSTRAINT chk_ticket_assignment
        CHECK (
            status = 'Open'
            OR assigned_technician_id IS NOT NULL
        ),

    CONSTRAINT chk_ticket_resolution
        CHECK (
            (status = 'Resolved' AND resolved_at IS NOT NULL)
            OR
            (status <> 'Resolved' AND resolved_at IS NULL)
        ),

    CONSTRAINT chk_resolution_time
        CHECK (
            resolved_at IS NULL
            OR resolved_at >= created_at
        )
);

-- 6. COMMENTS
CREATE TABLE comments (
    comment_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    ticket_id INTEGER NOT NULL
        REFERENCES tickets(ticket_id) ON DELETE RESTRICT,

    technician_id INTEGER NOT NULL
        REFERENCES technicians(technician_id) ON DELETE RESTRICT,

    comment_text TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_comment_text
        CHECK (LENGTH(TRIM(comment_text)) > 0)
);

-- 7. TICKET STATUS HISTORY
CREATE TABLE ticket_status_history (
    history_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    ticket_id INTEGER NOT NULL
        REFERENCES tickets(ticket_id) ON DELETE RESTRICT,

    old_status VARCHAR(20),
    new_status VARCHAR(20) NOT NULL,

    changed_by INTEGER
        REFERENCES technicians(technician_id) ON DELETE RESTRICT,

    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_old_status
        CHECK (
            old_status IS NULL
            OR old_status IN ('Open', 'In Progress', 'Resolved')
        ),

    CONSTRAINT chk_new_status
        CHECK (
            new_status IN ('Open', 'In Progress', 'Resolved')
        ),

    CONSTRAINT chk_status_changed
        CHECK (
            old_status IS NULL
            OR old_status <> new_status
        )
);

COMMIT;
