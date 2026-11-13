
-- AUCA IT Help Desk Database
-- File: 07_status_triggers.sql
-- Installs triggers in the existing database.

BEGIN;

-- 1. Create the trigger function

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


-- 2. Trigger for new tickets

CREATE TRIGGER trg_ticket_created
AFTER INSERT ON tickets
FOR EACH ROW
EXECUTE FUNCTION record_ticket_status_history();


-- 3. Trigger for ticket status updates

CREATE TRIGGER trg_ticket_status_changed
AFTER UPDATE OF status ON tickets
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION record_ticket_status_history();

COMMIT;
