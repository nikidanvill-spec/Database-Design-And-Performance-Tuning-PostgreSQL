# Database Design Report

This report explains how a conceptual entity-relationship design for Better Digital Limited (BDL),
a fictional consumer electronics manufacturer, was turned into a working PostgreSQL database.
The implementation is in [`01_database_design/schema.sql`](../01_database_design/schema.sql).

## Business context

BDL produces a wide range of consumer electronics, such as radios, stereo components, digital
clocks and universal remotes, and sells them in bulk to retailers. The company has branches in several
major U.S. cities and about 6,000 staff in six departments: Central Management, Sales & Marketing,
Personnel, Inventory, Accounts and Manufacturing.

Key figures that shaped the design:

* about 75,000 retail customers
* about 3,500 products, each assembled from electronic components such as resistors, capacitors, controller chips and power supplies
* 39 trusted suppliers, many of whom supply overlapping components
* up to 2,000 new sales and up to 700 component orders placed with suppliers each day
* one warehouse, with a restock level and a minimum stock level for every product

## What was built

The conceptual design was converted into an implementation-level schema by resolving every
many-to-many relationship with a junction table and adding foreign keys. The result is seven core
tables (`staff`, `customer`, `supplier`, `product`, `component`, `sale`, `bdl_orders`), three
junction tables (`sale_line`, `order_line`, `assembly`) and one lookup table (`payment_method`).
The script also loads sample data and ends with four example business queries.

![Implementation-level ERD generated in DBeaver](../01_database_design/erd.png)

## Design decisions

### Renaming the order table

`order` is a reserved word in SQL, so the table for purchase orders placed with suppliers is named
`bdl_orders`. The prefix also makes it clear that these are BDL's own purchase orders.

### Data types

* `decimal(10,2)` for `salary`, `list_price`, `actual_price` and `price`: exact decimal arithmetic with room for salaries in the hundreds of thousands.
* `varchar(50)` for `component_code` and `product_code`: codes can mix letters and digits, which makes them readable without looking up the description (for example `MOTHERB1`).
* `bytea` for `product_manual` and `assembly_program`, which hold raw binary data.
* `smallint` for `line_num`, because an order has about 10 to 15 lines.

### Resolving many-to-many relationships

| Junction table | Resolves | Extra attributes |
|---|---|---|
| `sale_line` | `sale` and `product` | `quantity`, `actual_price` |
| `assembly` | `product` and `component` | `quantity` |
| `order_line` | `bdl_orders` and `component` | `qty_ordered`, `price`, `qty_received` |

The primary key of `order_line` is `(order_num, line_num)`. The line number is unique only within
an order, so it is what distinguishes one component line from another on the same order.

### Foreign keys

| Table | Column | References |
|---|---|---|
| `sale` | `customer_id` | `customer` |
| `sale` | `staff_id` | `staff` |
| `sale` | `payment_code` | `payment_method` |
| `bdl_orders` | `staff_id` | `staff` |
| `bdl_orders` | `supplier_id` | `supplier` |
| `component` | `supplier_id` | `supplier` |
| `order_line` | `order_num` | `bdl_orders` |
| `order_line` | `component_code` | `component` |
| `sale_line` | `sale_num` | `sale` |
| `sale_line` | `product_code` | `product` |
| `assembly` | `product_code` | `product` |
| `assembly` | `component_code` | `component` |

### Payment methods as a lookup table

Payment methods must be easy to change over time. Storing them in `payment_method`, and having
`sale.payment_code` reference it, means a method can be added or retired without altering the
`sale` table.

### Integrity rules enforced in the database

* Salary of at least $25,000, and `department` and `position` limited to the allowed values, with check constraints.
* Non-negative `stock_count`, `restock_level`, `list_price` and `price`, and `minimum_level` between 0 and `restock_level`.
* `qty_ordered` greater than 0, and `qty_received` between 0 and `qty_ordered`, because suppliers do not always ship a full order at once.
* Status codes restricted to the valid values: `P` or `C` for supplier orders, and `P`, `I`, `X`, `B` or `S` for sales.
* Cancelled sales are marked `X` rather than deleted, so sales history is preserved.

The reasoning for each constraint is written next to the table definition in the SQL file.

## Example queries

The end of `schema.sql` answers four business questions:

1. Which products are below their minimum stock level?
2. How many "in progress" orders does each supplier have, in alphabetical order of supplier name?
3. What are the full details of the most recently shipped sale or sales, without hard-coding the date?
4. Which ten products sold the most units in 2025, ranked by units sold (using a window function)?
