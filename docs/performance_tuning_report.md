# Performance Tuning Report

This report documents the diagnosis and tuning of slow queries on the BDL PostgreSQL database
(about 75,000 customers and roughly 700,000 sales), plus a trigger for real-time reporting. The SQL
is in [`02_performance_tuning/`](../02_performance_tuning/).

## Method

* Performance was measured with `EXPLAIN (ANALYZE)`.
* Each query version was run six times. The first run was discarded to remove first-run caching effects, and the other five were averaged.
* The exception is Query 4 Version B, which averaged about 5,528,274 ms (about 92 minutes) per run. Six runs were impractical, so it was run four times, with the first discarded and the other three averaged.
* All versions of a query returned identical results.
* Part 1 compares two versions of each query on the full dataset. Parts 2 and 3 run on a smaller copy of the tables, so their timings are not comparable with Part 1.

The slower version of each query on the full dataset:

| Query | Slower version | Average execution time (ms) |
|---|---|---|
| 1 | B | 68.603 |
| 2 | B | 2,140.328 |
| 3 | B | 2.011 |
| 4 | B | 5,528,274.399 |

## Part 1: Comparing query versions (full dataset)

### Query 1: customers with backordered 2025 sales, grouped by activity level

| Version | Approach | Estimated cost | Avg. execution (ms) |
|---|---|---|---|
| A | inner join with `count(distinct customer_id)` | 14702.62..15286.06 | 64.078 |
| B | `exists` subquery with `count(*)` | 14564.92..14576.49 | 68.603 |

Version A joins and then removes duplicate customers with `count(distinct ...)`, which needs a larger
hash aggregate. Version B filters customers earlier with `exists`, so the grouping is simpler and its
estimated cost is lower. In practice the two perform about the same, because both scan the same
`sale_head` rows for 2025 backorders and neither filter is selective enough for an index scan. Run-to-run
variation comes from building large hash tables.

### Query 2: products that have never been sold

| Version | Approach | Estimated cost | Avg. execution (ms) |
|---|---|---|---|
| A | `not exists` against `sale_line` | 2081.03..2081.04 | 34.804 |
| B | `except` of sold product codes, joined back to `product` | 0.00..169793.20 | 2,140.328 |

Version A becomes a hash anti-join: each product is checked against a hashed list of sold product
codes with no large temporary data. Version B makes PostgreSQL materialise both sets, hash or sort
them, compute the set difference and then join back for the description. That extra work makes it about 60
times slower.

### Query 3: programmers in Manufacturing or Sales & Marketing

| Version | Approach | Estimated cost | Avg. execution (ms) |
|---|---|---|---|
| A | one `where` with `department in (...)` | 180.34..180.52 | 1.270 |
| B | `union` of two filtered queries | 0.00..357.12 | 2.011 |

Version A needs one scan. Version B scans the table twice and then runs a duplicate-elimination step,
even though no duplicates can occur.

### Query 4: recalculated activity level for every customer

| Version | Approach | Estimated cost | Avg. execution (ms) |
|---|---|---|---|
| A | `left join` to `sale_head`, filter in the join condition, `group by` | 72796.72..72984.22 | 525.743 |
| B | correlated subquery in the `select` list | 7187.69..1436119485.48 | 5,528,274.399 |

Version B runs its subquery once per customer. That is 75,000 loops, each doing a full sequential
scan of `sale_head` and filtering out about 700,000 rows, and PostgreSQL could not rewrite it.
Version A scans `sale_head` once with a parallel hash left join and then aggregates. **Rewriting the
correlated subquery as a join made Query 4 about 10,500 times faster, from about 92 minutes to about
0.5 seconds**, and the estimated cost fell by a factor of about 19,700.

## Part 2: Index experiments (smaller copy of the data)

An index was created on the slower version of each query, the query was re-run, and the index was
dropped before the next experiment.

| Query | Index | Baseline (ms) | With index (ms) | Change |
|---|---|---|---|---|
| 1 | `sale_head(customer_id, status, sale_date)` | 3.617 | 2.861 | about 21% faster |
| 2 | `sale_line(product_code)` | 74.754 | 67.552 | about 10% faster |
| 3 | `staff(position, department)` | 1.918 | 0.308 | about 84% faster |
| 3 | `staff(department, position)` | 1.918 | 0.302 | about 84% faster |
| 4 | `sale_head(status, sale_date)` | 4,028.434 | 4,074.681 | no change, index unused |
| 4 | `sale_head(customer_id)` | 4,028.434 | 18.084 | about 99.6% faster |
| 4 | `sale_head(customer_id, status, sale_date)` | 4,028.434 | 15.181 | about 99.6% faster |

What the results show:

* **Queries 1 and 2:** the estimated cost did not change, because the planner kept using sequential scans on the small copy. The modest speed-ups are within run-to-run variation, so they are weak evidence.
* **Query 3:** a composite index matching both filter columns lets PostgreSQL use an index scan, and the estimated cost fell from 361.71 to 129.18. The column order made no practical difference (0.4 percentage points, within variance).
* **Query 4:** an index on `(status, sale_date)` was never used, because the correlated subquery is matched on `customer_id`, which the index lacks. An index on `customer_id` alone allowed a bitmap index scan per customer. The composite index on `(customer_id, status, sale_date)` covers every condition in the subquery and was about 16% faster again.

## Part 3: Real-time activity recalculation with a trigger

Source: [`activity_trigger.sql`](../02_performance_tuning/activity_trigger.sql)

A customer's activity is the number of completed sales (`status = 'S'`) in the previous calendar year
divided by 4, the average completed sales per quarter. Instead of recomputing it in a scheduled batch
job, a row-level trigger on `sale_head` keeps it current.

* A helper function, `recalc_customer_activity(customer_id)`, updates `customer.activity`.
* The trigger function fires after each insert, update or delete on `sale_head` and calls the helper for the affected customer.
* If an update changes `customer_id`, activity is recalculated for both the old and the new customer.
* On update, the trigger fires only when `customer_id`, `status` or `sale_date` changes, so unrelated edits do not cause recalculation.
* `date_trunc('year', current_date)` makes the window follow the calendar instead of being fixed to 2025.

**Test:** the starting activity values of six sample customers matched the expected values. Then, for
one customer (Gigatron):

| Step | Activity |
|---|---|
| Starting value | 4.25 |
| Insert a completed 2025 sale | 4.50 (+0.25) |
| Change that sale's status to `X` (cancelled) | 4.25 |
| Delete the sale | 4.25 |

## Part 4: Additional tuning

### Materialised view for the slowest activity query

A materialised view, `activity_view`, stores the results of the slow correlated-subquery version of
the activity query.

| Query | Estimated cost | Avg. execution (ms) |
|---|---|---|
| Original correlated subquery | 1098121.66..1098126.66 | 4,317.072 |
| `select * from activity_view` | 0.00..34.00 | 0.322 |

The view is about 13,400 times faster, because reading it is a single sequential scan with no joins,
filters or per-row subqueries.

**Limitation:** a materialised view does not update when the underlying tables change. With up to 2,000
new sales a day, it would go stale quickly and would need frequent refreshes, each re-running the
original query. It suits reporting that tolerates old data. The trigger in Part 3 is the better fit
when activity must be current.

### Clustered index on `sale_line`

Query: `select * from sale_line where sale_num between 10000 and 70000;`

| Condition | Estimated cost | Avg. execution (ms) | Plan |
|---|---|---|---|
| Baseline (primary key on `product_code, sale_num`) | 0.00..3354.87 | 18.266 | sequential scan |
| `cluster` on the primary key | 0.00..3354.87 | 16.307 | sequential scan |
| Index on `sale_num` | 192.62..1484.42 | 7.262 | index range scan |
| `cluster` on the `sale_num` index | 0.29..410.69 | 1.994 | near-sequential range scan |

The primary key is ordered by `product_code` first, so matching `sale_num` rows are scattered across
the table and clustering on it barely helps. A dedicated `sale_num` index cut execution time by
about 60%. Clustering the table on that index stored the matching rows together and made the query
about nine times faster than baseline. Physical ordering matters as much as the index itself, and
clustering helps only when the clustering key matches the query's filter.

## Summary

| Finding | Result |
|---|---|
| Rewriting a correlated subquery as a join (Query 4, full dataset) | about 92 minutes to about 0.5 seconds |
| Composite index on `sale_head(customer_id, status, sale_date)` (Query 4, smaller copy) | 4,028 ms to 15 ms |
| Composite index on `staff` (Query 3, smaller copy) | about 84% faster |
| Materialised view of the activity query | 4,317 ms to 0.3 ms, but stale until refreshed |
| Clustering `sale_line` on the `sale_num` index | 18.3 ms to 2.0 ms |
| Trigger | activity stays current without a batch job |
