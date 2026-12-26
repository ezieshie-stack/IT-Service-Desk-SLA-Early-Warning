# Requirement: Early-Warning Flag and Day-2 Escalation

## 1. Business need
- Baseline (May 2016): 7,508 tickets, 77.5% met SLA.
- Tickets that take more than 3 days almost never meet SLA (12.8% met across all tickets). In May, 24.8% of
  tickets took more than 3 days.
- Passing tickets between teams did not explain the misses in a fair test (tickets passed on early met SLA no
  less often: 49.3% vs 40.3%). That weakens the hand-off idea without settling the cause, so this requirement
  does not change routing.

Most SLA misses come from a small group of tickets that run past 3 days, and today nobody is told about them
until the target has already been missed. This requirement gives the service desk an early warning: it points
a senior person at the riskiest tickets the moment they are logged, and alerts team leads before an ageing
ticket crosses the 3-day mark.

## 2. The rule
**Tier 1: flag at opening**
- When a ticket is logged, the model gives it a risk score (0 to 1).
- Tickets in the top 10% (score about 0.63 or above, about 24 a day) are flagged and assigned a senior owner.

**Tier 2: day-2 check**
- Any ticket still open 48 hours after it was logged sends an alert to the team lead of the group holding it
  (about 55 a day across all groups, on top of the flagged tickets). The rule runs on SLA hours, but this
  workload estimate counts elapsed hours from logging, because the data does not record paused time, so it is
  if anything on the high side. Tickets with no resolve date are not counted as open.

**What each role does**
- **Senior owner (Tier 1):** reviews the flagged ticket within 1 working hour, confirms the right group has it,
  agrees a target fix date with that group, and checks progress daily until it is resolved.
- **Team lead (Tier 2):** within 4 working hours of the alert, either assigns the ticket to a named analyst with
  a plan to resolve it before 72 hours, or escalates it to the senior owner with a reason.

## 3. Business rules and exceptions
1. The flag stays with the ticket if it is passed to another group. The senior owner stays the same.
2. The 48-hour clock uses the same rules as the SLA clock: time paused by the SLA (for example, waiting for the
   caller) does not count.
3. Critical and High tickets are flagged like any other ticket. Their SLA targets are reviewed separately (see
   section 6), because they almost never meet SLA today (1.9% and 0.5%).
4. Only the senior owner can remove a flag, and must record a reason (for example, "duplicate ticket").
5. A ticket that is resolved and then reopened keeps its original flag status and its original logged time.

## 4. Acceptance criteria
1. **Given** a new ticket whose risk score is in the top 10%,
   **when** the ticket is logged,
   **then** it is marked "Flagged" and assigned a senior owner within 15 minutes.
2. **Given** a ticket that is still open 48 SLA hours after it was logged,
   **when** the 48-hour mark is reached,
   **then** the team lead of the group currently holding it receives an alert within 15 minutes.
3. **Given** a new ticket whose risk score is below the top-10% cut-off,
   **when** the ticket is logged,
   **then** it is not flagged and follows the normal process, and it is still checked at 48 hours.
4. **Given** a flagged ticket,
   **when** it is passed to a different group,
   **then** it stays "Flagged" and keeps the same senior owner.
5. **Given** a flagged ticket,
   **when** anyone other than the senior owner tries to remove the flag, or the senior owner tries without a reason,
   **then** the system blocks the change.

## 5. How success is measured
Measured monthly, against the May 2016 baseline. Targets use the cautious case: 25% of the slow flagged tickets
fixed within 3 days.

| Measure | Baseline (May 2016) | Target |
|---|---|---|
| SLA % (all tickets) | 77.5% | 78.5% (about +1 point) |
| Flagged tickets that met SLA | 41.3% | 52% |
| Share of tickets over 3 days | 24.8% | 23.5% |

Estimated gain: if 25% / 50% of the 393 slow flagged tickets were fixed within 3 days, SLA would rise by
about +1.1 / +2.2 points. These are upper estimates (tickets fixed in 1-3 days were probably easier).

## 6. Out of scope
- Changing how tickets are routed between groups.
- Changing SLA targets (covered by a separate Critical/High target review).
