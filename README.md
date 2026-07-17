# Database Performance Tuning & Query Optimization (PostgreSQL)

University of Otago, DATA403 Assignments 1 and 2

## Overview
This project covers relational database design and performance tuning on a live PostgreSQL
database, including diagnosing a critical query bottleneck and building trigger-based
real-time reporting.

## What this demonstrates
- Relational database design from a specification
- Diagnosing and resolving a severe query performance bottleneck, reducing execution time
  by several orders of magnitude through indexing and query rewriting
- Building a trigger and materialized view to support real-time reporting on a live database
- Writing and optimizing complex SQL queries

## Repository contents
- `Design_Specification.pdf` - database design brief
- `Database_Design_Schema.sql` – schema and design implementation
- `Database_Design_Report.pdf` – written report for Assignment 1
- `Performance_Tuning_Specification.pdf` – performance tuning brief
- `Optimized_Queries.sql` – optimized queries
- `Trigger_Implementation.sql` – trigger implementation
- `Performance_Tuning_Report.pdf` – full write-up of the diagnosis,
  tuning approach, and results

## Notes
This was completed as graduate coursework. The Assignment 2 report includes before/after
benchmarking showing the performance improvement from indexing and query rewriting.

## Entity Relationship Diagram (ERD)
This schema supports order tracking, inventory management, and customer sales reporting.

<img width="463" height="709" alt="ERD" src="https://github.com/user-attachments/assets/e3624b61-6270-4203-832a-e476c81fdcf8" />


