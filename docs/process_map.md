# Process Map: As-Is and To-Be

Numbers on the as-is map come from `sql/01_tickets.sql` and `sql/02_root_cause.sql` (all 24,918 tickets).
Numbers on the to-be map come from `notebooks/04_early_warning.ipynb` and `notebooks/05_recommendations.ipynb`
(May 2016 test month).

## As-is

```mermaid
flowchart LR
    subgraph Caller
        A([Problem reported by phone])
        H{Fix works?}
        Z([Closed])
    end
    subgraph ServiceDesk[Service desk]
        B[Log ticket, set priority]
        C[Assign to a group]
    end
    subgraph Resolvers[Resolver groups]
        D[Work on ticket]
        E{Fixed?}
        F[Pass to another group]
        G[Resolve]
    end
    A --> B --> C --> D --> E
    E -- No --> F -- "45.6% of tickets passed on at least once" --> D
    E -- Yes --> G --> H
    H -- "No: 1.1% reopened" --> D
    H -- Yes --> Z
```

Outcome today: 63.4% of tickets met SLA. 33.2% took more than 3 days, and those met SLA only 12.8% of the time.
Nobody is warned about a slow ticket until its target has already been missed.

## To-be

```mermaid
flowchart LR
    subgraph Caller
        A([Problem reported by phone])
        Z([Closed])
    end
    subgraph ServiceDesk[Service desk]
        B[Log ticket, set priority]
        R{Risk score in top 10%?}
        C[Assign to a group]
    end
    subgraph Senior[Senior owner]
        S[Review within 1 hour, agree fix date, check daily]
    end
    subgraph Resolvers[Resolver groups]
        D[Work on ticket]
        T{Still open at 48 hours?}
        L[Team lead alerted: named analyst and plan before 72 hours]
        G[Resolve]
    end
    A --> B --> R
    R -- "Yes: about 24 a day" --> S --> C
    R -- No --> C
    C --> D --> T
    T -- "Yes: about 65 a day not already flagged" --> L --> D
    T -- No --> G --> Z
```

Changes from the as-is process:
1. **Flag at opening:** the model scores every new ticket; the riskiest 10% go to a senior owner.
2. **Day-2 check:** any ticket still open at 48 hours alerts the team lead of the group holding it.
3. **Routing is unchanged:** the fair test showed hand-offs are a symptom of hard tickets, not the cause.

Full rules and acceptance criteria: [escalation_requirement.md](escalation_requirement.md).
