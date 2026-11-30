# Database Design and Performance Tuning in PostgreSQL

A relational database built from a set of business requirements, followed by a performance investigation:
finding why queries were slow, fixing them with query rewrites and indexes, and keeping a reporting
column current with a trigger.

**Tools:** PostgreSQL, SQL, PL/pgSQL, `EXPLAIN (ANALYZE)`

## The scenario

Better Digital Limited (BDL) is a fictional consumer electronics manufacturer with about 6,000 staff,
75,000 retail customers, 3,500 products and 39 suppliers, processing up to 2,000 sales a day. The
project has two parts:

1. **Database design:** turn a conceptual ERD into a normalized PostgreSQL schema with integrity constraints.
2. **Performance tuning:** diagnose slow queries on a larger BDL dataset (about 700,000 sales), tune them, and add real-time reporting.

## Highlights

| What | Result |
|---|---|
| Rewrote a correlated subquery as a left join (full dataset) | about 92 minutes to about 0.5 seconds, around 10,500 times faster |
| Composite index on `sale_head(customer_id, status, sale_date)` (smaller copy) | 4,028 ms to 15 ms |
| Composite index on `staff(position, department)` (smaller copy) | about 84% faster |
| Materialized view of the activity query | 4,317 ms to 0.3 ms (needs a refresh to stay current) |
| Clustered index on `sale_line` | 18.3 ms to 2.0 ms |
| Trigger on `sale_head` | customer activity recalculates on every insert, update or delete, with no batch job |

The rewrite and the indexes were measured on different data (the full dataset and a smaller copy),
so their timings should not be compared with each other. Methods and the full numbers are in the
[performance tuning report](docs/performance_tuning_report.md).

## What this demonstrates

* Designing a normalized 8-table core schema with primary keys, foreign keys, junction tables and check constraints that enforce business rules.
* Reading `EXPLAIN (ANALYZE)` plans to find the cause of a slow query.
* Comparing alternative query formulations (`exists` against joins, `not exists` against `except`, `union` against `in`, subqueries against joins) with repeatable benchmarks.
* Choosing indexes by column order and coverage, including showing when an index is not used.
* Using a materialized view and table clustering, and explaining their limits.
* Writing a PL/pgSQL trigger for real-time reporting.

## Repository structure

```
.
├── README.md
├── 01_database_design/
│   ├── schema.sql                      # tables, constraints, sample data, example queries
│   └── erd.png                         # entity-relationship diagram
├── 02_performance_tuning/
│   ├── optimized_queries.sql           # query versions, index experiments, additional tuning
│   └── activity_trigger.sql            # trigger that keeps customer activity current
└── docs/
    ├── database_design_report.md       # design decisions and justification
    └── performance_tuning_report.md    # diagnosis, benchmarks and results
```

![Entity-relationship diagram](01_database_design/erd.png)

## How to run

**Database design.** The schema script is self-contained. It drops and recreates the tables, loads
sample data and runs four example queries:

```
createdb bdl
psql -d bdl -f 01_database_design/schema.sql
```

**Performance tuning.** The scripts in `02_performance_tuning/` run against a larger BDL database
(a `bdl` schema with `customer`, `sale_head`, `sale_line`, `product` and `staff` tables, about
75,000 customers and 700,000 sales). That dataset is not included in this repository, so these files
are provided to show the queries, indexes and trigger. They need a database with the same tables,
and the `bdl` schema on the search path, to run. The trigger requires PostgreSQL 14 or later.

## Notes

* The schema in `01_database_design` and the `bdl` database used for tuning are separate: the tuning database uses `sale_head` where the design schema uses `sale`.
* Sample data is fictional.
