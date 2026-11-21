-- AUCA University IT Help Desk Database
-- 01_schema.sql - Run once in an EMPTY database.
-- PostgreSQL 18
-- After deployment, do not rerun on the populated database.

BEGIN;

CREATE TABLE requesters (
    requester_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    requester_role VARCHAR(20) NOT NULL,
    CONSTRAINT chk_requester_role
        CHECK (requester_role IN ('Student', 'Faculty', 'Staff'))
);

CREATE TABLE technicians (
    technician_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE categories (
    category_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE computers (
    computer_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_code VARCHAR(30) NOT NULL,
    room_code VARCHAR(20) NOT NULL,
    location_text TEXT,
    retired_at TIMESTAMPTZ,
    -- room_code repeats the room part of computer_code (for example,
    -- 423 in 423-01). This is a deliberate redundancy kept for simple
    -- room queries. The constraint stops the two values disagreeing.
    CONSTRAINT chk_computer_code_room
        CHECK (split_part(computer_code, '-', 1) = room_code)
);

-- A room-based code may be reused after the previous computer is retired.
-- Historical tickets retain the permanent computer_id reference.
CREATE UNIQUE INDEX uq_active_computer_code
    ON computers (computer_code)
    WHERE retired_at IS NULL;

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
    CONSTRAINT chk_ticket_title CHECK (LENGTH(TRIM(title)) > 0),
    CONSTRAINT chk_ticket_priority CHECK (priority IN ('Low', 'Medium', 'High')),
    CONSTRAINT chk_ticket_status
        CHECK (status IN ('Open', 'In Progress', 'Resolved')),
    CONSTRAINT chk_ticket_assignment
        CHECK (status = 'Open' OR assigned_technician_id IS NOT NULL),
    CONSTRAINT chk_ticket_resolution
        CHECK (
            (status = 'Resolved' AND resolved_at IS NOT NULL)
            OR (status <> 'Resolved' AND resolved_at IS NULL)
        ),
    CONSTRAINT chk_resolution_time
        CHECK (resolved_at IS NULL OR resolved_at >= created_at)
);

CREATE TABLE comments (
    comment_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ticket_id INTEGER NOT NULL
        REFERENCES tickets(ticket_id) ON DELETE RESTRICT,
    technician_id INTEGER NOT NULL
        REFERENCES technicians(technician_id) ON DELETE RESTRICT,
    comment_text TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_comment_text CHECK (LENGTH(TRIM(comment_text)) > 0)
);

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
        CHECK (old_status IS NULL OR old_status IN ('Open', 'In Progress', 'Resolved')),
    CONSTRAINT chk_new_status
        CHECK (new_status IN ('Open', 'In Progress', 'Resolved')),
    CONSTRAINT chk_status_changed
        CHECK (old_status IS NULL OR old_status <> new_status)
);

-- Automatically add initial status history and record valid transitions.
-- Caveat: changed_by is the assigned technician, not a verified actor identity.
CREATE OR REPLACE FUNCTION record_ticket_status_history()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'Open' THEN
            RAISE EXCEPTION 'New tickets must start Open';
        END IF;

        INSERT INTO ticket_status_history (
            ticket_id,
            old_status,
            new_status,
            changed_by,
            changed_at
        )
        VALUES (
            NEW.ticket_id,
            NULL,
            NEW.status,
            NULL,
            NEW.created_at
        );

        RETURN NEW;
    END IF;

    IF OLD.status IS DISTINCT FROM NEW.status THEN

        IF NOT (
            (OLD.status = 'Open'
             AND NEW.status = 'In Progress')
            OR
            (OLD.status = 'In Progress'
             AND NEW.status = 'Resolved')
        ) THEN
            RAISE EXCEPTION
                'Invalid status transition: % to %',
                OLD.status,
                NEW.status;
        END IF;

        INSERT INTO ticket_status_history (
            ticket_id,
            old_status,
            new_status,
            changed_by,
            changed_at
        )
        VALUES (
            NEW.ticket_id,
            OLD.status,
            NEW.status,
            NEW.assigned_technician_id,
            CURRENT_TIMESTAMP
        );

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_ticket_created
AFTER INSERT ON tickets
FOR EACH ROW
EXECUTE FUNCTION record_ticket_status_history();

CREATE TRIGGER trg_ticket_status_changed
AFTER UPDATE OF status ON tickets
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION record_ticket_status_history();

-- Prevent new ticket assignments to retired computers.
CREATE OR REPLACE FUNCTION validate_ticket_computer()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.computer_id IS NOT NULL THEN

        -- Check only new or changed computer references.
        IF TG_OP = 'INSERT'
           OR NEW.computer_id IS DISTINCT FROM OLD.computer_id
        THEN
            -- Lock the computer against concurrent retirement.
            PERFORM 1
            FROM computers
            WHERE computer_id = NEW.computer_id
              AND retired_at IS NULL
            FOR SHARE;

            IF NOT FOUND THEN
                RAISE EXCEPTION
                    'Computer % does not exist or is retired',
                    NEW.computer_id;
            END IF;
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_ticket_computer
BEFORE INSERT OR UPDATE OF computer_id
ON tickets
FOR EACH ROW
EXECUTE FUNCTION validate_ticket_computer();

COMMIT;