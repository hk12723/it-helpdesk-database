
-- AUCA IT Help Desk Database
-- 08_computer_retirement.sql
-- Prevent new ticket assignments to retired computers.

BEGIN;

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
