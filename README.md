# Pizza Restaurant POS Analysis: A Business Analysis Case Study

Self-directed business analysis case study on a full year of real point-of-sale data from a public dataset: **21,350 orders, 49,574 pizzas, ~$818K in revenue (2015)**. I worked it end to end the way a BA would: data, findings, process, requirements, testing and a recommendation.

![Dashboard](Images/Dashboard.png)

## The business question
Where is the restaurant under pressure, where is it wasting money, and what should it change first?

## Data
- **Source:** [Maven Analytics, "Pizza Place Sales"](https://mavenanalytics.io/data-playground) (public dataset)
- **Period:** January 1 – December 31, 2015
- **Structure:** 4 related tables (orders, order details, pizzas, pizza types), loaded into MySQL with primary and foreign keys
- The dataset does not include the restaurant's location, staffing, costs or wait times

## Approach
| Step | Tools | Output |
|---|---|---|
| Structure and analyze the data | MySQL (JOINs, CASE, subqueries, CTEs) | [analysis.sql](SQL/analysis.sql) |
| Visualize and model | Excel (pivot tables, heatmap, SUMIFS, XLOOKUP, what-if model) | [Workbook](Excel/Pizza_Pos_Analysis.xlsx) |
| Frame the project | Confluence | [Project brief](Docs/Project%20Brief.pdf), [Stakeholder register](Docs/Stakeholder%20Register.pdf) |
| Map the process | BPMN swimlanes (draw.io) | As-is and to-be maps (below) |
| Write and track requirements | Jira (Kanban), user stories with Given/When/Then criteria | 2 epics, 5 stories |
| Trace and test | Excel | Requirements traceability matrix (RTM), 6 UAT test cases |
| Recommend | Confluence | [One-page recommendation](Docs/Recommendation%20Lunch%20operations.pdf) |

## Key findings
1. **Demand is concentrated.** 55% of orders arrive in 5 hours (12–2 PM and 5–8 PM). The 12–2 PM window alone drives **27% of annual revenue ($217,944)**, and earns about 3x more per hour than off-peak.
2. **Weekday lunch is the real rush.** 15.8 lunch orders per day on weekdays vs 9.2 on weekends (about 72% more). On weekends, the peak moves to dinner (19.3 vs 18.6 orders per day).
3. **The kitchen carries the load.** Each order averages 2.32 pizzas; kitchen output more than doubles at noon (9 to 19 pizzas per hour), peaking at 49 pizzas in one hour.
4. **Popularity isn't profitability.** The best seller by units (Big Meat, small) isn't a top-5 earner; 4 of 96 menu items sell fewer than 120 units a year.
5. **Holidays drive the biggest days.** The two best revenue days were US Thanksgiving and the day after, so forecasts should follow the holiday, not the date.

![Revenue heatmap by weekday and hour](Images/Heatmap.png)

## Recommendation
| # | Recommendation | Owner | When |
|---|---|---|---|
| 1 | Start tracking ticket times (order placed to boxed) | Store manager | Weeks 1–2 |
| 2 | Pre-prep components (dough, sauces, top toppings, boxes) before 11:30 | Kitchen manager | Week 1 |
| 3 | Schedule more kitchen staff for weekday lunch | Store manager | Weeks 3–4 |
| 4 | Move weekend staff from lunch to dinner | Store manager | Weeks 3–4 |
| 5 | Review the 4 slow sellers (keep, rework or remove) | Owner | Month 2 |

**Estimated impact:** about **$4,900 a year** (range $2,700–$7,100, ~0.6% of revenue), from protecting lunch orders and moving 130 weekend-lunch hours to dinner. The estimate is built on clearly labelled low / expected / high assumptions, and the changes cost almost nothing. The larger benefit is visibility: management currently cannot see whether the kitchen keeps up during its most valuable window.

![Impact model](Images/Impact%20Model.png)

## Process: as-is vs to-be
**As-is** (assumed standard flow, to be validated by observing a shift):

![As-is process](Images/Pizza_AsIs_Process.png)

**To-be** (green = new step, amber = changed step):

![To-be process](Images/Pizza_ToBe_Process.png)

## Requirements and testing
- **Jira backlog:** 2 epics, 5 user stories with testable acceptance criteria, prioritized with MoSCoW
- **RTM:** traces each requirement from finding to stakeholder to objective to Jira story to UAT test. Building it exposed a gap: my first objective (measuring ticket times) had no story or test, so I added one and moved it into progress.
- **UAT:** 6 test cases written from the acceptance criteria. Checking one against real data showed a 20% "heavy day" threshold would never trigger (the busiest day is only 19% above average), so the threshold was flagged for review before build.

![Jira backlog](Images/Jira%20Backlog.png)

![RTM](Images/RTM.png)

![UAT test cases](Images/UAT.png)

## Limitations
- The data shows when demand spikes, not whether service actually broke: there are no ticket or wait times.
- No staffing, labour or food cost data, so the impact model relies on stated assumptions.
- The process maps are an assumed standard flow and would be validated with staff.
- One year of data; holiday effects should be checked against other years.

## How I built this
This is a self-directed practice project, not work for a real business. I used Claude (an AI assistant) as a coach: it explained BA methods, set practice exercises, provided worked examples and reviewed my drafts. I ran the SQL analysis and built the Excel workbook, dashboard and impact model; I wrote the project brief, stakeholder register, user stories, RTM, UAT cases and recommendation, with AI feedback. The as-is and to-be process maps and the organization of the SQL file were drafted by AI from my analysis and recommendations.

## Author
**Darshal Thumar**, Computer Science (Honours) student, Algoma University
