# Database Design & Performance Tuning (PostgreSQL)

Relational database design and query performance tuning on a live PostgreSQL database - from an
initial schema build through diagnosing and fixing a severe query-performance bottleneck, and
building trigger-based real-time reporting.

## Business problem

A distribution business (staff, customers, suppliers, products, sales, and assembly of composite
products) needed a normalised relational schema built from a design brief, plus reporting queries
that stay fast as the underlying tables grow. Two of the reporting queries had multiple valid ways
to write the same logic - the project compares those versions under PostgreSQL's query planner to
find which one actually performs at scale, then fixes the slow ones.

## Key results

- Designed and implemented a normalised schema (staff, customer, supplier, product, component,
 sale, sale_line, assembly) with primary/foreign keys and check constraints enforcing business
 rules directly in the database (e.g. minimum salary, valid department/position values).
- Diagnosed a query that recalculates customer activity using a correlated subquery: it averaged
 **~5,528,274 ms (~92 minutes) per run**. Rewriting it as a single join-and-aggregate query
 (Version A) cut that to **~526 ms** - roughly a **10,000x** reduction in execution time, with no
 change in output.
- Compared indexed vs non-indexed execution plans across several other queries using
 `EXPLAIN ANALYZE`, with before/after timing tables for each (e.g. a composite index on
 `sale_line(product_code)` improved one query's execution time by ~9.6%).
- Built a trigger (`activity_trigger`) that automatically recalculates a customer's rolling
 activity score on insert/update/delete of their sales, so the reported value is always current
 without a scheduled batch job - verified with live insert/update/delete tests.

## What this demonstrates
- Relational database design from a specification
- Diagnosing and resolving a severe query performance bottleneck, reducing execution time
  by several orders of magnitude through indexing and query rewriting
- Building a trigger and materialized view to support real-time reporting on a live database
- Writing and optimizing complex SQL queries

## Repository contents

Database-Design-Performance-Tuning/
├── reports/
│   ├── Database_Design_Report.pdf           # Written report for Assignment 1
│   ├── Design_Specification.pdf             # Database design brief
│   ├── Performance_Tuning_Report.pdf        # Diagnosis, tuning approach, and results
│   └── Performance_Tuning_Specification.pdf # Performance tuning brief
├── sql/
│   ├── Database_Design_Schema.sql           # Schema and design implementation
│   ├── Optimized_Queries.sql                # Optimized queries
│   └── Trigger_Implementation.sql           # Trigger implementation
└── README.md                                # Project overview and documentation

## Entity Relationship Diagram (ERD)
This schema supports order tracking, inventory management, and customer sales reporting.

<img width="463" height="709" alt="ERD" src="https://github.com/user-attachments/assets/e3624b61-6270-4203-832a-e476c81fdcf8" />


