# Data Dictionary

## Source
- Dataset: Incident management process enriched event log, UCI Machine Learning Repository
  (Amaral, Fantinato and Peres, 2018, DOI 10.24432/C57S4H), licence CC BY 4.0.
- Raw file: 141,712 rows, one row per status change. 24,918 tickets, opened 29 Feb 2016 to 16 Feb 2017.
- Clean file: `data/tickets.csv`, one row per ticket, built by `sql/01_tickets.sql`.

## Measure definitions

| Measure | Definition | Rule used |
|---|---|---|
| Met SLA | The ticket was fixed within the time target set for its priority. | The ticket's final `made_sla` value (its last row). 1 = met, 0 = missed. |
| SLA % | The share of tickets that met their target. | Tickets with `made_sla` = 1, divided by all tickets. Overall: 63.4%. |
| Hand-off | The ticket was passed to another team or person. | `reassignment_count`: the number of times the group or analyst changed. |
| Reopened | The caller said the fix did not work, so the ticket was opened again. | `reopen_count` greater than 0. |
| Resolution hours | How long the ticket took from being logged to being fixed. | `resolved_at` minus `opened_at`, in hours. Blank when there is no resolve date. Median: 22.1 hours. |

## Columns in tickets.csv

| Column | Meaning | Type | Notes |
|---|---|---|---|
| ticket_id | The ticket's reference number | text | renamed from `number` |
| opened_at | When the ticket was logged | date-time | |
| resolved_at | When the ticket was marked fixed | date-time | blank for 1,556 tickets |
| closed_at | When the ticket was closed for good | date-time | usually a few days after resolved |
| priority | How urgent the ticket is, set from impact and urgency | text | 1 - Critical to 4 - Low |
| impact | How much of the business is affected | text | 1 - High to 3 - Low |
| urgency | How fast the caller needs it fixed | text | 1 - High to 3 - Low |
| category | The type of problem | text | anonymised (Category 1, 2, ...) |
| subcategory | A more detailed type of problem | text | anonymised |
| assignment_group | The team that finished the ticket | text | blank for 2,157 tickets |
| contact_type | How the caller reached the desk | text | 99% phone |
| reassignment_count | Times the ticket was passed to another team or person | whole number | |
| reopen_count | Times the caller rejected the fix | whole number | |
| made_sla | Whether the ticket met its SLA target | 1 or 0 | 1 = met |
| resolution_hours | Hours from logged to fixed | decimal | calculated |

## Cleaning decisions
1. Last row per ticket: Kept only each ticket's final row, because the raw file has one row per status change. Counting rows gives an SLA rate of 93.5%; counting tickets gives the true 63.4%.
2. Ties on the same minute: When two rows have the same update time, the row with the higher `sys_mod_count` (the update counter) is treated as the later one. Without this, the choice between them would be random (example: ticket INC0000047, two updates at 09:14).
3. Missing values (`?`): Read as blank, not as text, so they are not counted as a real value.
4. Tickets with no resolved date (1,556): Resolution hours left blank. Using the close date instead would add the automatic waiting time before closing, which is not real work time. These tickets still count in SLA %.
5. Columns dropped: 22 of the 36 columns are not used, such as caller, "opened by" and "updated by" IDs, location and vendor.

## Known limits
1. assignment_group is the group on the ticket's last row (the one that finished it), not the first group it was sent to. A group that receives other teams' passed-on tickets can look worse than it is.
2. Critical and High tickets met SLA 1.9% and 0.5% of the time. The data does not yet show whether this is a real service failure or a target that could not be met.
3. Names, groups and categories are anonymised, so findings name "Group 70", not real teams.
4. Although tickets run from February 2016 to February 2017, 98.1% were opened in March-May 2016. SLA jumped from
   39.9% in March to 76.7% in April and 77.5% in May, for a reason the data does not show. Main findings were
   re-checked on April-May only (`sql/06_recheck_apr_may.sql`) and hold.
5. The 1,556 tickets with no resolve date met SLA 88.1% of the time with almost no hand-offs. 1,552 of them were
   marked Resolved in the same minute they were logged (`sql/02_root_cause.sql`, step 3a), so they are not treated
   as open tickets: they are left out of the fair test and of the 48-hour workload count.