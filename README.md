# IT Service Desk SLA: Finding the Tickets That Will Miss, at the Moment They Are Logged

An IT service desk met its SLA on 63.4% of tickets. I found that the misses come from tickets that run past 3 days,
tested whether passing tickets between teams explains them (a like-for-like test weakens that idea), and built an
early-warning flag that picks out the riskiest tickets when they are logged.

![SLA Early Warning dashboard](docs/dashboard.png)

**Dashboard:** [SLA Early Warning on Tableau Public](https://public.tableau.com/views/SLAEarlyWarning/SLAEarlyWarning)
**Requirement for the fix:** [docs/escalation_requirement.md](docs/escalation_requirement.md)

| SLA met | Where it fails | Hand-off test | Early warning | Fix |
|---|---|---|---|---|
| 63.4% of 24,918 tickets | Tickets over 3 days: 12.8% met | Passed on early did no worse (fair test: 49.3% vs 40.3%) | Riskiest 10% missed 58.7% (all May test tickets: 22.5%) | Flag at opening + day-2 escalation |

## The problem

The service desk logs every ticket in ServiceNow, but the raw export has one row per status change, not one row per
ticket, so even the basic SLA rate was easy to get wrong (counting rows gives 93.5%; counting tickets gives 63.4%).
Critical and High tickets almost never met their target, and the obvious suspect, tickets being passed between teams,
had never been tested properly. The desk needed to know where misses really come from and what it could change.

## What I did

1. **Wrote a data dictionary first** ([docs/data_dictionary.md](docs/data_dictionary.md)), so every number uses the
   same rule: one row per ticket, its final SLA status, resolution time in hours.
2. **Cleaned the data in SQL** (DuckDB): 141,712 status rows down to 24,918 tickets, using a window function to keep
   each ticket's last row and break same-minute ties ([sql/01_tickets.sql](sql/01_tickets.sql)).
3. **Tested the hand-off idea, not just the correlation.** Tickets passed on more often miss more (78% met at 0 hand-offs,
   19% at 4+), but slow tickets also have more time to be passed around. A fair test compared only tickets still open
   2 hours after logging ([sql/02_root_cause.sql](sql/02_root_cause.sql)).
4. **Built an early-warning model** in Python (scikit-learn) using only what is known when a ticket is logged:
   priority, category, first group, channel, hour and weekday. Trained on February-April 2016, tested on May 2016
   ([notebooks/04_early_warning.ipynb](notebooks/04_early_warning.ipynb)).
5. **Sized the gain and wrote the requirement**: SLA points, daily workload, a two-tier escalation rule, and
   Given/When/Then acceptance criteria ([notebooks/05_recommendations.ipynb](notebooks/05_recommendations.ipynb),
   [docs/escalation_requirement.md](docs/escalation_requirement.md), [docs/process_map.md](docs/process_map.md)).
6. **Built the dashboard** in Tableau Public from the clean ticket file.

## The result

| Finding | Evidence |
|---|---|
| Misses come from slow tickets | Fixed within 2 hours: 93.9% met. 1-3 days: 78.6%. Over 3 days: 12.8% (8,267 tickets) |
| Hand-offs did not explain the misses in a fair test | Tickets still open at 2 hours: passed on early 49.3% met vs 40.3% not passed on (1, 4 and 8 hours: passed on 5 to 9 points higher). This weakens the hand-off idea; it does not settle the cause |
| Critical and High almost never meet SLA | 1.9% of 270 Critical and 0.5% of 408 High tickets; Critical takes a median 80 hours |
| Risky tickets can be spotted at logging | Logistic regression AUC 0.773. Riskiest 10% of May tickets (750, about 24 a day): 58.7% missed, against 22.5% across all May test tickets |
| What drives risk | High priority, Categories 40, 55 and 45, and first assignment to Groups 9 or 10 |
| Size of the gain | If a senior owner got 25% to 50% of the 393 slow flagged tickets fixed within 3 days: about +1 to +2 SLA points |

**Recommendation (two tiers):** flagged tickets go to a senior owner at logging; any ticket still open at 48 hours
alerts the team lead of the group holding it (about 55 a day not already flagged, across groups). Routing stays as
it is, and the Critical/High targets get a separate review.

![To-be process map](docs/process_map_tobe.png)

As-is map and details: [docs/process_map.md](docs/process_map.md).

## Key decisions and why

**One row per ticket, last status wins.** `made_sla` changes during a ticket's life for 9,114 tickets. Counting rows
overstates SLA by 30 points, so every number uses the ticket's final row.

**Did not recommend cutting hand-offs.** The raw chart makes it look like the main cause. In the fair test, tickets
passed on early met SLA no less often than the rest, so the data gives no support for a routing rule. The test only
holds ticket age equal, so it weakens the hand-off idea without settling the cause.

**Tickets with no resolve date are left out of two calculations.** 1,556 tickets have a blank resolve date in the
log. The log shows 1,552 of them marked Resolved in the same minute they were logged; what happened to them before or
after that the data does not say. With no resolve date there is no way to tell whether such a ticket was open at
2 hours or at 48 hours, so the exclusion rule is exact: a ticket is in the fair test and the 48-hour workload count
only if it has a resolve date later than the cut-off. The first version counted blank resolve dates as still open.
These tickets still count in SLA %.

| Figure | Blank resolve dates counted as open (first version) | Blank resolve dates left out (current) |
|---|---|---|
| Fair test at 2 hours: passed on early vs not | 49.3% vs 46.8% | 49.3% vs 40.3% |
| Fair test at 1, 4 and 8 hours, not passed on | 49.0%, 45.4%, 44.0% | 43.7%, 37.6%, 34.7% |
| April and May, 2 hours | 59.8% vs 59.9% | 59.8% vs 54.4% |
| Open at 48 hours, May | 2,468 | 2,152 |
| Of those, not already flagged, per day | about 65 | about 55 |

Either way the test gives no support for a routing rule: tickets passed on early met SLA no less often.

**Logistic regression over random forest.** The forest was only slightly better (AUC 0.777, top 10% 60.5% missed).
Logistic regression can explain every flag, which matters when a team lead asks why a ticket was flagged.

**Features from the first row, not the last.** A ticket's final group and priority are only known at the end. Using
them would let the model "see the future", so the model only uses what was known at logging.

**Top 10%, not more.** Flagging 20% would catch more misses (44% vs 26%) but double the workload to about 48 a day,
and half the flags would be false alarms.

## Limits

- **The data is effectively three months (March-May 2016).** SLA jumped from 39.9% in March to 76.7% in April, for a
  reason the data does not show. I re-ran the main findings on April-May only and they hold (fair test 59.8% vs 54.4%;
  over 3 days 19.4% met) ([sql/06_recheck_apr_may.sql](sql/06_recheck_apr_may.sql)).
- **The gain is an upper estimate.** Tickets that were naturally fixed in 1-3 days were probably easier than the slow
  flagged ones, so they may not reach the same 94.8% met rate.
- **Anonymised data.** Groups and categories are numbers (Group 70, Category 40), not real team names.
- **Assignment group is the final group**, not the first, in the clean ticket file; the model uses the first group.

## Data

[Incident management process enriched event log](https://archive.ics.uci.edu/dataset/498), UCI Machine Learning
Repository (Amaral, Fantinato and Peres, 2018, DOI 10.24432/C57S4H), licence CC BY 4.0. Real, anonymised ServiceNow
event log from an IT company: 141,712 rows, 24,918 tickets. This is a portfolio project on public data, not client work.

## My role

Led the end-to-end analytical process, from business problem definition and SQL/Python-based analysis to results
validation, requirements development and solution design. Evaluated alternative approaches, established the top-10%
risk threshold and designed a two-tier escalation framework based on analytical findings. Owned the key business and
analytical decisions throughout the project.

## Technical detail

| Step | Tool | File |
|---|---|---|
| Load, clean, one row per ticket | DuckDB SQL (DBeaver) | `sql/01_tickets.sql` |
| Root cause, fair test | DuckDB SQL | `sql/02_root_cause.sql` |
| Features known at logging | DuckDB SQL | `sql/03_ticket_at_open.sql` |
| Early-warning model | Python, pandas, scikit-learn (JupyterLab) | `notebooks/04_early_warning.ipynb` |
| Sizing and workload | Python, pandas | `notebooks/05_recommendations.ipynb` |
| Re-check on April-May only | DuckDB SQL | `sql/06_recheck_apr_may.sql` |
| Dashboard | Tableau Public | link above |

Model setup: one-hot encoding (values seen fewer than 20 times grouped), time-based split (train 17,136 tickets,
test 7,508), metrics ROC AUC and miss rate in the top 10% of scores.

To reproduce: download the CSV from UCI and save it as `raw/incident_event_log.csv` (make the `raw` folder in the
repository root). Start DuckDB from the repository root (for example `duckdb sla.duckdb`) and run the SQL files in
number order (`.read sql/01_tickets.sql` and so on), then the two notebooks. File paths in the SQL are relative to
the repository root, so a client started from another folder needs the three paths in `sql/01_tickets.sql` and
`sql/03_ticket_at_open.sql` adjusted. The raw file (46 MB) and the DuckDB database are not stored in this repository.
