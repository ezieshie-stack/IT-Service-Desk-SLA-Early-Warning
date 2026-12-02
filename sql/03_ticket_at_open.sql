-- 03_ticket_at_open.sql
-- What was known when each ticket opened (its FIRST row), plus the final outcome.
CREATE OR REPLACE TABLE ticket_at_open AS
WITH first_rows AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY number
            ORDER BY strptime(sys_updated_at, '%d/%m/%Y %H:%M') ASC,
                     sys_mod_count ASC
        ) AS row_num
    FROM events
)
SELECT
    f.number                                  AS ticket_id,
    t.opened_at,
    f.priority                                AS priority_at_open,
    f.category                                AS category_at_open,
    COALESCE(f.assignment_group, 'Unknown')   AS first_group,
    f.contact_type,
    hour(t.opened_at)                         AS open_hour,
    dayname(t.opened_at)                      AS open_weekday,
    1 - t.made_sla                            AS missed_sla
FROM first_rows f
JOIN tickets t ON f.number = t.ticket_id
WHERE f.row_num = 1;

COPY ticket_at_open
TO 'C:/Users/ezies/projects/portfolio-showcase/public/SLA-rebuild/data/ticket_at_open.csv'
(HEADER, DELIMITER ',');