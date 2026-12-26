# Process Map: As-Is and To-Be

Drawn in draw.io (source file: [process_map.drawio](process_map.drawio)). Numbers on the as-is map come from
`sql/01_tickets.sql` and `sql/02_root_cause.sql` (all 24,918 tickets). Numbers on the to-be map come from
`notebooks/04_early_warning.ipynb` and `notebooks/05_recommendations.ipynb` (May 2016 test month).

## As-is

![As-is process map](process_map_asis.png)

Today 63.4% of tickets meet SLA. 33.2% take more than 3 days, and only 12.8% of those meet SLA. Nobody is warned
about a slow ticket until its target has already been missed.

## To-be

![To-be process map](process_map_tobe.png)

Changes from the as-is process (new steps in orange):
1. **Flag at opening:** every new ticket is scored; the riskiest 10% (about 24 a day) go to a senior owner.
2. **Day-2 check:** any ticket still open at 48 hours alerts the team lead of the group holding it (about 55 a day
   not already flagged, spread across groups).
3. **Routing is unchanged:** in the fair test, tickets passed on early did no worse, which weakens the idea that
   hand-offs cause the misses without settling the cause.

Full rules and acceptance criteria: [escalation_requirement.md](escalation_requirement.md).
