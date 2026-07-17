---------------------------------------------------------------------
-- Assignment 2  :  Database Administration

-- Names         : Nikita Danvill (8887029)

-- Paper         : DATA403

-- Lecturer      : Dr. Nigel Stanger

-- Institution   : University of Otago

-- Due Date      : 14 May 2026
----------------------------------------------------------------------

--###############
-- Section (3.1)
--###############

-----------------------------------------------------------------------

-- Query 1: Version A

explain (analyze)
select 
    c.activity,
    count(distinct c.customer_id) as num_of_customers
from bdl.customer c
join bdl.sale_head sh 
    on sh.customer_id = c.customer_id
where 
    sh.status = 'B'
    and sh.sale_date >= date '2025-01-01'
    and sh.sale_date <  date '2026-01-01'
group by 
    c.activity
order by 
    c.activity;


-- Query 1: Version B

explain (analyze)
select c.activity,
       count(*) as num_customers
from   bdl.customer c
where  exists (select 1
               from   bdl.sale_head s
               where  s.customer_id = c.customer_id
               and    s.status      = 'B'
               and    s.sale_date  >= date '2025-01-01'
               and    s.sale_date  <  date '2026-01-01')
group  by c.activity
order  by c.activity;

-----------------------------------------------------------------------

-- Query 2: Version A

explain (analyze)
select p.product_code,
       p.description
from   bdl.product p
where  not exists (select 1
                   from   bdl.sale_line sl
                   where  sl.product_code = p.product_code)
order  by p.product_code;

-- Query 2: Version B

explain (analyze)
select p.product_code,
       p.description
from   bdl.product p
where  p.product_code in (
           select product_code
           from   bdl.product
           except
           select product_code
           from   bdl.sale_line
       )
order  by p.product_code;

-----------------------------------------------------------------------

-- Query 3: Version A

explain (analyze)
select staff_id,
       surname,
       firstnames,
       phone,
       address,
       department,
       position,
       salary
from   bdl.staff
where  position   = 'Programmer'
and    department in ('Manufacturing', 'Sales & Marketing')
order  by staff_id;


-- Query 3: Version B

explain (analyze)
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   bdl.staff
where  position = 'Programmer'
and    department = 'Manufacturing'
union
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   bdl.staff
where  position = 'Programmer'
and    department = 'Sales & Marketing'
order  by staff_id;

-----------------------------------------------------------------------

-- Query 4: Version A

explain (analyze)
select c.customer_id, c.name,
	count(s.sale_num)/4.0 as activity
from bdl.customer c
left join bdl.sale_head s on s.customer_id = c.customer_id
	and s.status='S'
	and s.sale_date >= '2025-01-01'
	and s.sale_date < '2026-01-01'
group by c.customer_id, c.name
order by c.name;

-- Query 4: Version B

explain (analyze)
select c.customer_id, c.name,
(select count(s.sale_num)/4.0
	from bdl.sale_head s
	where s.customer_id = c.customer_id
		and s.status='S'
		and s.sale_date >= '2025-01-01'
		and s.sale_date < '2026-01-01'
) as activity
from bdl.customer c
order by c.name;

-------------------------------------------------------------------------------------------

--######################
-- Indexes (Section 3.2)
--######################

-- Baseline Performance of Worse Perfoming Version of All Four Queries Without Any Indexes

-- Query 1: Version B

explain(analyze) 
select c.activity,
       count(*) as num_customers
from   customer c
where  exists (select 1
               from   sale_head s
               where  s.customer_id = c.customer_id
               and    s.status      = 'B'
               and    s.sale_date  >= date '2025-01-01'
               and    s.sale_date  <  date '2026-01-01')
group  by c.activity
order  by c.activity;


-- Query 2: Version B

explain(analyze) 
select p.product_code,
       p.description
from   product p
where  p.product_code in (
           select product_code
           from   product
           except
           select product_code
           from   sale_line
       )
order  by p.product_code;


-- Query 3: Version B

explain(analyze) 
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   staff
where  position = 'Programmer'
and    department = 'Manufacturing'
union
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   staff
where  position = 'Programmer'
and    department = 'Sales & Marketing'
order  by staff_id;

-- Query 4: Version B

explain (analyze)
select c.customer_id, c.name,
(select count(s.sale_num)/4.0
	from sale_head s
	where s.customer_id = c.customer_id
		and s.status='S'
		and s.sale_date >= '2025-01-01'
		and s.sale_date < '2026-01-01'
) as activity
from customer c
order by c.name;


-------------------------------------------------------------------------------------------
--###########
-- Indexes
--###########

-- Query 1 Index

create index idx_salehead_id_status_date
on sale_head(customer_id, status, sale_date);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 1: Version B

explain (analyze) 
select c.activity,
       count(*) as num_customers
from   customer c
where  exists (select 1
               from   sale_head s
               where  s.customer_id = c.customer_id
               and    s.status      = 'B'
               and    s.sale_date  >= date '2025-01-01'
               and    s.sale_date  <  date '2026-01-01')
group  by c.activity
order  by c.activity;

drop index idx_salehead_id_status_date;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-------------------------------------------------------------------------------------------

-- Query 2 Index

create index idx_saleline_productcode
on sale_line(product_code);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 2: Version B

explain(analyze) 
select p.product_code,
       p.description
from   product p
where  p.product_code in (
           select product_code
           from   product
           except
           select product_code
           from   sale_line
       )
order  by p.product_code;

drop index idx_saleline_productcode;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-------------------------------------------------------------------------------------------

-- Query 3 Index A

create index idx_staff_position_dept
on staff(position, department);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 3: Version B

explain (analyze) 
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   staff
where  position = 'Programmer'
and    department = 'Manufacturing'
union
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   staff
where  position = 'Programmer'
and    department = 'Sales & Marketing'
order  by staff_id;

drop index idx_staff_position_dept;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;
-------------------------------------------------------------------------------------------

-- Query 3 Index B

create index idx_staff_dept_position
on staff(department, position);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 3: Version B

explain (analyze) 
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   staff
where  position = 'Programmer'
and    department = 'Manufacturing'
union
select staff_id, surname, firstnames, phone, address,
       department, position, salary
from   staff
where  position = 'Programmer'
and    department = 'Sales & Marketing'
order  by staff_id;

drop index idx_staff_dept_position;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;
-------------------------------------------------------------------------------------------

-- Query 4 Index A

create index idx_salehead_status_date
on sale_head(status, sale_date);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 4: Version B

explain (analyze)
select c.customer_id, c.name,
(select count(s.sale_num)/4.0
	from sale_head s
	where s.customer_id = c.customer_id
		and s.status='S'
		and s.sale_date >= '2025-01-01'
		and s.sale_date < '2026-01-01'
) as activity
from customer c
order by c.name;

drop index idx_salehead_status_date;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;
-------------------------------------------------------------------------------------------

-- Query 4 Index B

create index idx_salehead_id
on sale_head(customer_id);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 4: Version B

explain (analyze)
select c.customer_id, c.name,
(select count(s.sale_num)/4.0
	from sale_head s
	where s.customer_id = c.customer_id
		and s.status='S'
		and s.sale_date >= '2025-01-01'
		and s.sale_date < '2026-01-01'
) as activity
from customer c
order by c.name;

drop index idx_salehead_id;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;
-------------------------------------------------------------------------------------------

-- Query 4 Index C

create index idx_salehead_id_status_date
on sale_head(customer_id, status, sale_date);

select *
from pg_indexes
where schemaname like 'pg_temp_%'
and indexname not like '%_pk';

analyze Customer, Product, Sale_Head, Sale_Line, Staff;

-- Query 4: Version B

explain (analyze)
select c.customer_id, c.name,
(select count(s.sale_num)/4.0
	from sale_head s
	where s.customer_id = c.customer_id
		and s.status='S'
		and s.sale_date >= '2025-01-01'
		and s.sale_date < '2026-01-01'
) as activity
from customer c
order by c.name;

drop index idx_salehead_id_status_date;

analyze Customer, Product, Sale_Head, Sale_Line, Staff;
-------------------------------------------------------------------------------------------


--#################################
-- Additional Tuning (Section 3.4)
--#################################

-- 1) Materialised View

create materialized view activity_view as
select 
    c.customer_id,
    c.name,
    (select count(s.sale_num)/4.0
    from sale_head s
    where s.customer_id = c.customer_id
    and s.status = 'S'
    and s.sale_date >= '2025-01-01'
    and s.sale_date < '2026-01-01') as activity
from customer c
order by c.name;

explain (analyze)
select * from activity_view;

-------------------------------------------------------------------------------------------

-- 2a) Baseline

drop index if exists sale_line_sale_num_idx;
drop index if exists sale_line_custom_idx;

analyze sale_line;

explain (analyze)
select *
from sale_line
where sale_num between 10000 and 70000;


-- 2b) Cluster on PK

cluster sale_line using sale_line_pk;

explain (analyze)
select *
from sale_line
where sale_num between 10000 and 70000;


-- 2c) Index on sale_num

create index sale_line_sale_num_idx
on sale_line (sale_num);

analyze sale_line;

explain (analyze)
select *
from sale_line
where sale_num between 10000 and 70000;


-- 2d) Cluster on new index

cluster sale_line using sale_line_sale_num_idx;

analyze sale_line;

explain (analyze)
select *
from sale_line
where sale_num between 10000 and 70000;
