# Amazon Brazil SQL Case Study (MySQL)

I answered 14 business questions with SQL on the Olist Brazilian e-commerce dataset: 99,441 orders across 11 tables, from September 2016 to October 2018. Each question is written as a real request from a team at the company, such as logistics, finance or CRM, and each answer ends with what I would tell that team.

**Tools:** MySQL 8 (joins, CTEs, window functions, correlated subqueries, NOT EXISTS)

## Key findings

- **São Paulo carries the platform.** SP sellers fulfil 70,188 orders, more than 8 times the next state, Minas Gerais (7,930).
- **Credit card leads on volume and value.** It's used on 75,991 orders, about 4 times more than boleto, and has the highest average order value at 143.87 BRL.
- **Most customers buy once.** 96.9% of 96,096 customers placed a single order, so win-back offers make more sense than loyalty perks.
- **Median delivery is 10.22 days**, against a mean of 12.56. A small number of very slow deliveries pulls the average up.
- **November 2017 was the busiest month**, with 7,544 orders, in Black Friday week.
- **Two categories need attention.** security_and_services (2.50) and diapers_and_hygiene (3.26) have the lowest review scores.

## Choosing the right technique

I used plain JOIN + GROUP BY where it was enough, and switched only when another technique fixed a real problem:

| Technique | Where | Why |
|---|---|---|
| Window functions | Q2, Q4, Q8, Q9, Q11 | Running totals, rankings that keep ties, median |
| CTEs | Q3, Q4, Q8, Q9, Q11 | Total each order first, so multi-item orders aren't double-counted |
| NOT EXISTS | Q7, Q10, Q13 | Anti-joins without the NULL trap that NOT IN has |
| Correlated subqueries | Q1, Q5 | Easy to read when the outer list is small |

When I wrote the Q2 running total as a correlated subquery, it took 24 seconds for one category of 3,419 rows. The window function version ran in under 1 second for all 112,650 rows.

## Files

| File | What it is |
|---|---|
| `queries.sql` | All 14 queries, ready to run in MySQL 8 |
| `SQL_Case_Study.pdf` | Full write-up: business scenario, query, result and insight for each question |
| `data_dictionary.txt` | Every table and column, with row counts and sample values |

## How to run it

1. Download the [Olist Brazilian E-Commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and load it into a MySQL 8 database called `amazon`. My MySQL dump of the data is 144 MB, which is too large for GitHub, so it isn't included here.
2. Open `queries.sql` in MySQL Workbench and run one query at a time.
