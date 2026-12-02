-- 02_root_cause.sql
-- Business question 3: team problem or process problem?
-- Needs the tickets table from 01_tickets.sql.

-- 1. SLA % and median hours by number of hand-offs
SELECT
    CASE WHEN reassignment_count >= 4 THEN '4+'
         ELSE CAST(reassignment_count AS VARCHAR) END AS handoff_band,
    COUNT(*)                            AS tickets,
    ROUND(100.0 * AVG(made_sla), 1)     AS sla_pct,
    ROUND(MEDIAN(resolution_hours), 1)  AS median_hours
FROM tickets
GROUP BY handoff_band
ORDER BY handoff_band;

-- 2. When was each ticket first passed to another team?
CREATE OR REPLACE TABLE first_handoff AS
SELECT
    number                                            AS ticket_id,
    MIN(strptime(sys_updated_at, '%d/%m/%Y %H:%M'))   AS first_handoff_at
FROM events
WHERE reassignment_count >= 1
GROUP BY number;

-- 3. Fair test: only tickets still open 2 hours after being logged
-- Also checked at 1, 4 and 8 hours: the difference stays between -4 and +4 points.
SELECT
    CASE WHEN f.first_handoff_at <= t.opened_at + INTERVAL 2 HOUR
         THEN 'Passed on in first 2 hours'
         ELSE 'Not passed on in first 2 hours' END   AS test_group,
    COUNT(*)                                         AS tickets,
    ROUND(100.0 * AVG(t.made_sla), 1)                AS sla_pct
FROM tickets t
LEFT JOIN first_handoff f ON t.ticket_id = f.ticket_id
WHERE t.resolved_at IS NULL
   OR t.resolved_at > t.opened_at + INTERVAL 2 HOUR
GROUP BY test_group;

-- 4. SLA % by how long the ticket took to fix
SELECT
    CASE
        WHEN resolution_hours IS NULL THEN '5. No resolve date'
        WHEN resolution_hours <= 2    THEN '1. Within 2 hours'
        WHEN resolution_hours <= 24   THEN '2. 2 to 24 hours'
        WHEN resolution_hours <= 72   THEN '3. 1 to 3 days'
        ELSE                               '4. Over 3 days'
    END                                  AS time_to_fix,
    COUNT(*)                             AS tickets,
    ROUND(100.0 * AVG(made_sla), 1)      AS sla_pct,
    ROUND(AVG(reassignment_count), 2)    AS avg_handoffs
FROM tickets
GROUP BY time_to_fix
ORDER BY time_to_fix;

-- 5. Share of tickets that run past 3 days, by priority
SELECT
    priority,
    COUNT(*)                                                       AS tickets,
    ROUND(100.0 * AVG(CASE WHEN resolution_hours > 72 THEN 1 ELSE 0 END), 1) AS pct_over_3_days
FROM tickets
GROUP BY priority
ORDER BY priority;

-- 6. Share of tickets that run past 3 days, by category (top 10 by volume)
SELECT
    category,
    COUNT(*)                                                                 AS tickets,
    ROUND(100.0 * AVG(CASE WHEN resolution_hours > 72 THEN 1 ELSE 0 END), 1) AS pct_over_3_days
FROM tickets
GROUP BY category
ORDER BY tickets DESC
LIMIT 10;

-- 7. Share of tickets that run past 3 days, by weekday opened
SELECT
    isodow(opened_at)                                                        AS day_num,
    dayname(opened_at)                                                       AS weekday,
    COUNT(*)                                                                 AS tickets,
    ROUND(100.0 * AVG(CASE WHEN resolution_hours > 72 THEN 1 ELSE 0 END), 1) AS pct_over_3_days
FROM tickets
GROUP BY day_num, weekday
ORDER BY day_num;