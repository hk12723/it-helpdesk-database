
-- AUCA IT Help Desk
-- 02_sample_data.sql
-- Run once on a new, empty database.

BEGIN;

-- ========================================
-- 1. REQUESTERS (15)
-- ========================================

INSERT INTO requesters
(first_name, last_name, email, requester_role)
VALUES
('Alex', 'Morgan', 'alex.morgan@example.com', 'Student'),
('Emma', 'Wilson', 'emma.wilson@example.com', 'Student'),
('Daniel', 'Brown', 'daniel.brown@example.com', 'Student'),
('Sophia', 'Taylor', 'sophia.taylor@example.com', 'Student'),
('James', 'Anderson', 'james.anderson@example.com', 'Faculty'),
('Olivia', 'Thomas', 'olivia.thomas@example.com', 'Faculty'),
('Noah', 'Jackson', 'noah.jackson@example.com', 'Student'),
('Mia', 'White', 'mia.white@example.com', 'Student'),
('Liam', 'Harris', 'liam.harris@example.com', 'Staff'),
('Ava', 'Martin', 'ava.martin@example.com', 'Student'),
('Ethan', 'Clark', 'ethan.clark@example.com', 'Faculty'),
('Isabella', 'Lewis', 'isabella.lewis@example.com', 'Student'),
('Lucas', 'Walker', 'lucas.walker@example.com', 'Staff'),
('Amelia', 'Hall', 'amelia.hall@example.com', 'Student'),
('Henry', 'Allen', 'henry.allen@example.com', 'Student');

-- ========================================
-- 2. TECHNICIANS (4)
-- ========================================

INSERT INTO technicians
(first_name, last_name, email)
VALUES
('Michael', 'Scott', 'm.scott@example.com'),
('Sarah', 'Connor', 's.connor@example.com'),
('David', 'Miller', 'd.miller@example.com'),
('Anna', 'Kim', 'a.kim@example.com');

-- ========================================
-- 3. CATEGORIES (5)
-- ========================================

INSERT INTO categories
(category_name, description)
VALUES
('Network', 'Wi-Fi and internet connectivity'),
('Hardware', 'Computer and peripheral problems'),
('Software', 'Applications and operating systems'),
('Account', 'University accounts and login problems'),
('Printing', 'Printers and printing services');

-- ========================================
-- 4. COMPUTERS (10)
-- ========================================

INSERT INTO computers
(computer_code, room_code, location_text)
VALUES
('423-01', '423', 'Computer Laboratory'),
('423-02', '423', 'Computer Laboratory'),
('423-03', '423', 'Computer Laboratory'),
('423-04', '423', 'Computer Laboratory'),
('423-05', '423', 'Computer Laboratory'),
('301-01', '301', 'Faculty Office'),
('301-02', '301', 'Faculty Office'),
('215-01', '215', 'Classroom'),
('215-02', '215', 'Classroom'),
('110-01', '110', 'Library');

-- ========================================
-- 5. TICKETS (30)
-- ========================================
-- All tickets initially start as Open.
-- Later statements record their transitions.

INSERT INTO tickets
(requester_id, category_id,
 assigned_technician_id, computer_id,
 title, description, priority, created_at)
SELECT
    v.requester_id,
    v.category_id,
    v.technician_id,
    v.computer_id,
    v.title,
    v.description,
    v.priority,
    TIMESTAMPTZ '2026-10-01 09:00:00+06'
        + (v.seq - 1) * INTERVAL '1 day'
FROM (
    VALUES
    (1, 1, 1, NULL, NULL,
     'Wi-Fi unavailable', 'Cannot connect to campus Wi-Fi', 'High'),
    (2, 2, 4, NULL, 1,
     'Computer not starting', 'Lab computer will not boot', 'High'),
    (3, 3, 3, NULL, 2,
     'Application crash', 'Software closes unexpectedly', 'Medium'),
    (4, 4, 4, NULL, NULL,
     'Account locked', 'Cannot access university account', 'High'),
    (5, 5, 5, NULL, NULL,
     'Printer offline', 'Library printer not responding', 'Low'),
    (6, 6, 1, NULL, NULL,
     'Slow internet', 'Connection drops during class', 'Medium'),
    (7, 7, 2, 1, 3,
     'Broken keyboard', 'Keyboard keys are unresponsive', 'Low'),
    (8, 8, 3, 2, 4,
     'Software installation', 'Required software is missing', 'Medium'),
    (9, 9, 4, 3, NULL,
     'Password reset', 'Password reset assistance needed', 'Low'),
    (10, 10, 5, 4, NULL,
     'Printer paper jam', 'Printer repeatedly jams', 'Medium'),
    (11, 11, 2, 1, 1,
     'Monitor flickering', 'Lab monitor flickers intermittently', 'Medium'),
    (12, 12, 1, 2, NULL,
     'Unstable Wi-Fi', 'Frequent wireless disconnections', 'High'),

    (13, 13, 2, 1, 1,
     'Computer overheating', 'System becomes unusually hot', 'High'),
    (14, 14, 3, 2, 2,
     'Operating system error', 'Windows reports system errors', 'High'),
    (15, 15, 4, 3, NULL,
     'Email login problem', 'Unable to access university email', 'Medium'),
    (16, 1, 1, 4, NULL,
     'Network timeout', 'Network requests frequently time out', 'Medium'),
    (17, 2, 2, 1, 1,
     'Computer freezing', 'Lab computer freezes repeatedly', 'High'),
    (18, 3, 3, 2, 3,
     'Damaged mouse', 'Mouse buttons are not working', 'Low'),
    (19, 4, 4, 3, NULL,
     'Account permissions', 'Access to shared files denied', 'Medium'),
    (20, 5, 5, 4, NULL,
     'Printing failure', 'Print jobs remain in queue', 'Medium'),
    (21, 6, 1, 1, NULL,
     'Weak wireless signal', 'Wi-Fi signal weak in classroom', 'Medium'),
    (22, 7, 2, 2, 1,
     'Computer shuts down', 'Machine turns off unexpectedly', 'High'),

    (23, 8, 3, 3, 2,
     'Application update', 'Application requires updated version', 'Low'),
    (24, 9, 4, 4, NULL,
     'Password recovery', 'University account password forgotten', 'Medium'),
    (25, 10, 5, 1, NULL,
     'Printer driver issue', 'Printer driver needs reinstalling', 'Medium'),
    (26, 11, 1, 2, NULL,
     'Network configuration', 'Incorrect network configuration', 'High'),
    (27, 12, 2, 3, 1,
     'Computer RAM issue', 'Computer performance is very slow', 'High'),
    (28, 13, 3, 4, 5,
     'Software license issue', 'License activation unsuccessful', 'Medium'),
    (29, 14, 4, 1, NULL,
     'Two-factor authentication', 'Authentication code not received', 'Medium'),
    (30, 15, 5, 2, NULL,
     'Printer connection', 'Printer connection unavailable', 'Low')
) AS v
(seq, requester_id, category_id, technician_id,
 computer_id, title, description, priority)
ORDER BY v.seq;

-- ========================================
-- 6. INITIAL STATUS HISTORY (30)
-- ========================================

INSERT INTO ticket_status_history
(ticket_id, old_status, new_status, changed_by, changed_at)
SELECT
    ticket_id,
    NULL,
    'Open',
    NULL,
    created_at
FROM tickets;

-- ========================================
-- 7. MOVE 18 TICKETS TO IN PROGRESS
-- ========================================

UPDATE tickets
SET status = 'In Progress'
WHERE ticket_id BETWEEN 13 AND 30;

INSERT INTO ticket_status_history
(ticket_id, old_status, new_status, changed_by, changed_at)
SELECT
    ticket_id,
    'Open',
    'In Progress',
    assigned_technician_id,
    created_at + INTERVAL '1 day'
FROM tickets
WHERE ticket_id BETWEEN 13 AND 30;

-- ========================================
-- 8. RESOLVE 8 TICKETS
-- ========================================

UPDATE tickets
SET
    status = 'Resolved',
    resolved_at = created_at + INTERVAL '3 days'
WHERE ticket_id BETWEEN 23 AND 30;

INSERT INTO ticket_status_history
(ticket_id, old_status, new_status, changed_by, changed_at)
SELECT
    ticket_id,
    'In Progress',
    'Resolved',
    assigned_technician_id,
    resolved_at
FROM tickets
WHERE ticket_id BETWEEN 23 AND 30;

-- ========================================
-- 9. COMMENTS (20)
-- ========================================

INSERT INTO comments
(ticket_id, technician_id, comment_text, created_at)
SELECT
    ticket_id,
    assigned_technician_id,
    CASE
        WHEN status = 'Resolved'
            THEN 'Issue investigated and successfully resolved.'
        WHEN status = 'In Progress'
            THEN 'Technician is investigating the reported problem.'
        ELSE
            'Technician assigned; awaiting initial inspection.'
    END,
    created_at + INTERVAL '12 hours'
FROM tickets
WHERE ticket_id BETWEEN 11 AND 30;

COMMIT;
