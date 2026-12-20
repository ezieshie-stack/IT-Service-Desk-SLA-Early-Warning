-- 01_tickets.sql
-- Source: UCI "Incident management process enriched event log" (CC BY 4.0)
-- One row per status change, not per ticket. '?' means missing.
-- Paths are relative to the repository root: put the raw file at raw/incident_event_log.csv
-- and run DuckDB from the repository root (see "To reproduce" in the README).

-- 1. Shortcut to the raw file
CREATE OR REPLACE VIEW events AS
SELECT *
FROM read_csv('raw/incident_event_log.csv',
              nullstr = '?');

-- 2. Check: 141,712 rows, 24,918 tickets
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT number) AS total_tickets
FROM events;

-- 3. Trap 1: counting rows gives the wrong SLA rate (93.5%)
SELECT ROUND(100.0 * AVG(CASE WHEN made_sla THEN 1 ELSE 0 END), 1) AS sla_pct_wrong
FROM events;

-- 4. Overall SLA: last row per ticket (ties broken by sys_mod_count). Expect 24,918 tickets, 63.4% met.
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY number
            ORDER BY strptime(sys_updated_at, '%d/%m/%Y %H:%M') DESC,
                     sys_mod_count DESC
        ) AS row_num
    FROM events
)
SELECT
    COUNT(*)                                                    AS tickets,
    SUM(CASE WHEN made_sla THEN 1 ELSE 0 END)                   AS met_sla,
    ROUND(100.0 * AVG(CASE WHEN made_sla THEN 1 ELSE 0 END), 1) AS sla_pct
FROM ranked
WHERE row_num = 1;

-- 5. Clean table: one row per ticket, real dates, resolution hours
CREATE OR REPLACE TABLE tickets AS
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY number
            ORDER BY strptime(sys_updated_at, '%d/%m/%Y %H:%M') DESC,
                     sys_mod_count DESC
        ) AS row_num
    FROM events
)
SELECT
    number                                          AS ticket_id,
    strptime(opened_at,   '%d/%m/%Y %H:%M')         AS opened_at,
    strptime(resolved_at, '%d/%m/%Y %H:%M')         AS resolved_at,
    strptime(closed_at,   '%d/%m/%Y %H:%M')         AS closed_at,
    priority,
    impact,
    urgency,
    category,
    subcategory,
    assignment_group,
    contact_type,
    reassignment_count,
    reopen_count,
    CASE WHEN made_sla THEN 1 ELSE 0 END            AS made_sla,
    date_diff('minute',
              strptime(opened_at,   '%d/%m/%Y %H:%M'),
              strptime(resolved_at, '%d/%m/%Y %H:%M')) / 60.0 AS resolution_hours
FROM ranked
WHERE row_num = 1;

-- Check: expect 24,918 tickets, 23,362 with hours, median 22.1
SELECT
    COUNT(*)                           AS tickets,
    COUNT(resolution_hours)            AS with_hours,
    ROUND(MEDIAN(resolution_hours), 1) AS median_hours
FROM tickets;

-- 6. Export the clean table for Tableau (one row per ticket)
COPY tickets
TO 'data/tickets.csv'
(HEADER, DELIMITER ',');

-- 7. Baseline: SLA % by priority
SELECT
    priority,
    COUNT(*)                          AS tickets,
    ROUND(100.0 * AVG(made_sla), 1)   AS sla_pct
FROM tickets
GROUP BY priority
ORDER BY priority;

-- 8. Baseline: SLA % by assignment group (groups with 100+ tickets), worst first
SELECT
    assignment_group,
    COUNT(*)                              AS tickets,
    ROUND(100.0 * AVG(made_sla), 1)       AS sla_pct,
    ROUND(AVG(reassignment_count), 2)     AS avg_handoffs
FROM tickets
GROUP BY assignment_group
HAVING COUNT(*) >= 100
ORDER BY sla_pct;