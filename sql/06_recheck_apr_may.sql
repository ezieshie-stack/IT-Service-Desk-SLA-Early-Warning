-- 06_recheck_apr_may.sql
-- Re-check the main findings on April-May 2016 only (after the SLA jump)
-- Needs the tickets and first_handoff tables from 01_tickets.sql and 02_root_cause.sql.

-- 1. Fair test: hand-offs in the first 2 hours (tickets with no resolve date left out, as in 02)
SELECT
    CASE WHEN f.first_handoff_at <= t.opened_at + INTERVAL 2 HOUR
         THEN 'Passed on in first 2 hours'
         ELSE 'Not passed on in first 2 hours' END   AS test_group,
    COUNT(*)                                         AS tickets,
    ROUND(100.0 * AVG(t.made_sla), 1)                AS sla_pct
FROM tickets t
LEFT JOIN first_handoff f ON t.ticket_id = f.ticket_id
WHERE t.opened_at >= '2016-04-01' AND t.opened_at < '2016-06-01'
  AND t.resolved_at > t.opened_at + INTERVAL 2 HOUR
GROUP BY test_group;

-- 2. SLA % by time to fix
SELECT
    CASE WHEN resolution_hours IS NULL THEN '5. No resolve date'
         WHEN resolution_hours <= 2  THEN '1. Within 2 hours'
         WHEN resolution_hours <= 24 THEN '2. 2-24 hours'
         WHEN resolution_hours <= 72 THEN '3. 1-3 days'
         ELSE '4. Over 3 days' END        AS time_to_fix,
    COUNT(*)                              AS tickets,
    ROUND(100.0 * AVG(made_sla), 1)       AS sla_pct
FROM tickets
WHERE opened_at >= '2016-04-01' AND opened_at < '2016-06-01'
GROUP BY time_to_fix
ORDER BY time_to_fix;

-- 3. SLA % by priority
SELECT priority, COUNT(*) AS tickets, ROUND(100.0 * AVG(made_sla), 1) AS sla_pct
FROM tickets
WHERE opened_at >= '2016-04-01' AND opened_at < '2016-06-01'
GROUP BY priority
ORDER BY priority;