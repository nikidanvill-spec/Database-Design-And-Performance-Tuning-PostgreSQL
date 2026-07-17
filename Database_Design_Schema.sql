---------------------------------------------------------------------
-- Assignment 1  : Database Implementation

-- Name          : Nikita Danvill (8887029)

-- Paper         : DATA403

-- Lecturer      : Dr. Nigel Stanger

-- Institution   : University of Otago

-- Due Date      : 2 April 2026
-----------------------------------------------------------------------

-- DROP TABLES

drop table if exists assembly cascade;
drop table if exists order_line cascade;
drop table if exists sale_line cascade;
drop table if exists bdl_orders cascade;
drop table if exists sale cascade;
drop table if exists component cascade;
drop table if exists product cascade;
drop table if exists customer cascade;
drop table if exists supplier cascade;
drop table if exists staff cascade;
drop table if exists payment_method cascade;

--  TABLES

/*The staff table stores details of the people who work at Better Digital Limited (BDL). Salary is the total amount paid in U.S. dollars for the year with the
 *  lowest being $25,000 and the highest being in the hundred of thousands of dollars. A check constraint is used to ensure that no salary lower than $25,000 
 * can be entered. Departments are limited to Central Management, Sales & Marketing, Personnel, Inventory, Accounts, and Manufacturing. A check constraint is 
 * added to ensure that only one of these values are entered for the department attribute. Positions are limited to  'CEO', 'CTO', 'CFO', 'CIO', 'Director', 
 * 'President', 'Vice-President', 'Manager', 'Personal Assistant', 'Secretary', 'Technician', 'Researcher', 'Designer', 'Assembler', 'Programmer', 
 * 'Contractor', 'Sales Representative', 'Accountant', or 'Inventory', 'Assistant'. A check constraint is added to ensure that only one of these values are
 *  entered for the position attribute.*/
--

create table staff (
    staff_id   integer         not null,
    surname    varchar(50)     not null,
    firstnames varchar(100)    not null,
    phone      varchar(25)     not null,
    address    varchar(200)    not null,
    department varchar(25)     not null,
    position   varchar(25)     not null,
    salary     decimal(10,2)   not null check (salary >= 25000),
    --
    constraint staff_pk primary key (staff_id),
    constraint staff_department check (department in (
        'Central Management', 'Sales & Marketing', 'Personnel',
        'Manufacturing', 'Inventory', 'Accounts')),
    constraint staff_position check (position in (
        'CEO', 'CTO', 'CFO', 'CIO', 'Director', 'President', 'Vice-President',
        'Manager', 'Personal Assistant', 'Secretary', 'Technician', 'Researcher',
        'Designer', 'Assembler', 'Programmer', 'Contractor', 'Sales Representative',
        'Accountant', 'Inventory', 'Assistant'))
);

--
/*The supplier table contains details of the trusted suppliers (currently 39) that BDL sources their components from,
 *  which does not change very often. */
--

create table supplier (
    supplier_id    integer      not null,
    name           varchar(100) not null,
    contact_person varchar(100) not null,
    phone          varchar(25)  not null,
    address        varchar(200) not null,
    email          varchar(100) not null,
    --
    constraint supplier_pk primary key (supplier_id)
);

--
/*The component table stores details about the components that are sourced from suppliers and used to assemble products. The stock_count cannot be negative.
 *  An assumptions is that component_code and suppliers_code can have a mixture of numeric and letter characters as having letters make it easier to identify
 *  the component that corresponds to the code for example ‘MOTHERB1’ for a motherboard . suppliers_code is the supplier’s identification number for a 
 * component while component-code is BDL’s identification number for a component.*/
--

create table component (
    component_code varchar(50)  not null,
    supplier_id    integer      not null, 
    suppliers_code varchar(50)  not null,
    description    varchar(250) not null,
    stock_count    integer      not null default 0 check (stock_count >= 0),
    --
    constraint component_pk primary key (component_code),
    constraint component_fk_supplier foreign key (supplier_id) references supplier
);

--
/*The bdl_orders table stores the orders made by BDL to suppliers each day for components. ‘”order”’ was renamed to bdl_orders because order is a reserved
 *  SQL term. The status for the order cannot only be either ‘P’ meaning an order is still in progress or ‘C’ meaning that an order has been fulfilled or
 *  completed. Cancelled orders are simply deleted. Due_date can be null because the delivery date may not be available on the date of the order.*/
--

create table bdl_orders (
    order_num   integer  not null,
    staff_id    integer  not null,   
    supplier_id integer  not null,
    order_date  date     not null,
    due_date    date,                
    status      char(1)  not null check (status in ('P', 'C')),
    --
    constraint bdl_orders_pk primary key (order_num),
    constraint bdl_orders_fk_supplier foreign key (supplier_id) references supplier,
    constraint bdl_orders_fk_staff    foreign key (staff_id)    references staff
);

--
/*The order_line table was added to address the many-to-many relationship between bdl_orders and component tables. It stores additional details about each 
 * order that is not stored in the bdl_orders table such as the quantity ordered (qty_ordered), the order price, and the quantity of components received 
 * (qty_received) because suppliers may not always be able to ship all of the ordered components at once. line_num stores the line number of a component in an
 *  order. Since each order has approximately 10-15 lines, line_num is a smallint datatype. The smallest number of lines that an order can have is 1 line so 
 * lin_num must be grater than 0. The qty_ordered  and price attributes cannot be negative and qty_received must be greater than or equal to zero but less than 
 * or equal to the qty_ordered. Since you cannot order zero items (as there would be no need for a record of that), the constraint check (qty_ordered > 0) 
 * will be used as opposed to (qty_ordered >= 0). */
--
create table order_line (
    order_num      integer       not null,
    line_num       smallint      not null check (line_num > 0),
    component_code varchar(50)   not null,
    qty_ordered    integer       not null check (qty_ordered > 0),
    price          decimal(10,2) not null check (price >= 0),
    qty_received   integer       not null default 0
                                check (qty_received >= 0 and qty_received <= qty_ordered),
    --
    constraint order_line_pk primary key (order_num, line_num),
    constraint order_line_fk_order     foreign key (order_num)      references bdl_orders,
    constraint order_line_fk_component foreign key (component_code) references component
);

--
/*The payment_method table was created to store one of the possible payment types allowed in the sale table. A table was used to allow the flexibility to 
 * easily modify payment methods overtime which may include new insertions or deletions*/
--

create table payment_method (
    payment_code varchar(3)  not null,
    description varchar(50) not null,
    --
    constraint payment_method_pk primary key (payment_code)
);

--
/* The Customer table stores details of the retail customers of Better Digital Limited (BDL). BDL currently has about 75,000 customers on its books. 
 * Activity records the average number of completed sales to the customer per quarter during the previous twelve months. A default of 0 is used as Activity 
 * should always have a value. */
--

create table customer (
    customer_id    integer      not null,
    name           varchar(100) not null,
    contact_person varchar(100) not null,
    phone          varchar(25)  not null,
    address        varchar(200) not null,
    email          varchar(100) not null,
    activity       numeric(5,2) not null default 0,
    --
    constraint customer_pk primary key (customer_id)
);

--
/* The Sale table stores details of each sales transaction made by BDL. A check constraint is added to Status to ensure only valid values can be entered: 
 * 'P' (pending), 'I' (in progress), 'X' (cancelled), 'B' (backordered), or 'S' (shipped). Note that cancelled sales are marked with 'X' rather than deleted, 
 * so that sale history is preserved. customer_id is a foreign key referencing the Customer table. staff_id is a foreign key referencing the Staff table. 
 * payment_code is a foreign key referencing the payment_method table. */
--

create table sale (
    sale_num    integer     not null,
    sale_date   date        not null,
    payment_code varchar(3)  not null,
    status      char(1)     not null check (status in ('P', 'I', 'X', 'B', 'S')),
    customer_id integer     not null,
    staff_id    integer     not null,
    --
    constraint sale_pk primary key (sale_num),
    constraint sale_fk_customer       foreign key (customer_id)  references customer (customer_id),
    constraint sale_fk_staff          foreign key (staff_id)     references staff (staff_id),
    constraint sale_fk_payment_method foreign key (payment_code)  references payment_method (payment_code)
);

--
/* The Product table stores details of the products manufactured by BDL. BDL currently manufactures about 3500 different products. check constraints are added
 *  to Stock_Count, Restock_Level, and List_Price to ensure values cannot be negative. Minimum_Level has an additional check constraint to ensure it falls 
 * between 0 and the value of Restock_Level. Product_Manual and Assembly_Program are bytea as they store raw binary data. */
--

create table product (
    product_code     varchar(50)  not null,
    description      varchar(200) not null,
    stock_count      integer      not null check (stock_count >= 0),
    restock_level    integer      not null check (restock_level >= 0),
    minimum_level    integer      not null check (minimum_level >= 0 and minimum_level <= restock_level),
    list_price       numeric(10,2) not null check (list_price >= 0),
    product_manual   bytea        not null,
    assembly_program bytea        not null,
    --
    constraint product_pk primary key (product_code)
);

--
/* The Sale_Line table was resolves the many-to-many relationship between the Sale and Product tables. It stores additional details about each sale such as
 *  the quantity sold and the actual price at the time of sale. A check constraint is added to ensure Quantity cannot be zero or negative and Actual_Price 
 * cannot be negative. Sale_Num is a foreign key referencing the Sale table. Product_Code is a foreign key referencing the Product table. */
--

create table sale_line (
    sale_num     integer       not null,
    product_code varchar(50)   not null,
    quantity     integer       not null check (quantity >= 1),
    actual_price numeric(10,2) not null check (actual_price >= 0),
    --
    constraint sale_line_pk primary key (sale_num, product_code),
    constraint sale_line_fk_sale    foreign key (sale_num)     references sale (sale_num),
    constraint sale_line_fk_product foreign key (product_code) references product (product_code)
);

--
/* The Assembly table resolves the many-to-many relationship between Product and Component. It stores which components and how many are needed to assemble a 
 * product. A check constraint is added to Quantity to ensure it cannot  be negative. Product_Code is a foreign key referencing the Product table. 
 * Component_Code is a foreign key referencing the Component table. */
--

create table assembly (
    product_code   varchar(50) not null,
    component_code varchar(50) not null,
    quantity       integer     not null check (quantity >= 0),
    --
    constraint assembly_pk primary key (product_code, component_code),
    constraint assembly_fk_product   foreign key (product_code)   references product (product_code),
    constraint assembly_fk_component foreign key (component_code) references component (component_code)
);


-- DATA ENTRY

insert into staff (staff_id, surname, firstnames, phone, address, department, position, salary) values
    (101, 'Doe',     'John Samuel',   '(646)465-1506', '1 North St, New York, NY',          'Central Management', 'CEO',        280000),
    (202, 'Swift',   'Taylor Anne',   '(415)652-6175', '2 West Ave, San Francisco, CA',      'Sales & Marketing',  'Manager',    90000),
    (303, 'Jackson', 'Michael Dean',  '(872)305-7051', '3 South Rd, Chicago, IL',            'Manufacturing',      'Assembler',  46000),
    (404, 'Lavinge', 'Avril Sarah',   '(832)869-9283', '4 East St, Houston, TX',             'Accounts',           'Accountant', 75000),
    (505, 'Sheran',  'Edwin Mathew',  '(214)729-2015', '5 North Dr, Dallas, TX',             'Inventory',          'Technician', 57000),
    (606, 'Gilbert', 'Elena Marie',   '(617)784-9693', '6 South St, Boston, MA',             'Personnel',          'Manager',    82000),
    (707, 'Beiber',  'Justin Cole',   '(310)467-5771', '7 West Park, Beverly Hills, CA',     'Manufacturing',      'Contractor', 95000);

insert into supplier (supplier_id, name, contact_person, phone, address, email) values
    (1, 'Chinese Parts',        'Jeremy Xhaio',   '(562)221-5803', '10 Apple Rd, Long Beach, CA', 'j.xhaio@chinaparts.com'),
    (2, 'Tech Shop',            'Kaityln Owen',   '(512)483-4171', '20 Orange Ave, Austin, TX',   'k.owen@techshop.com'),
    (3, 'Boston Technologies',  'Nigel Stanger',  '(781)313-6711', '30 Pine St, Boston, MA',      'nigel@btech.com'),
    (4, 'Tech Mart',            'Jada Kim',       '(973)444-5423', '40 Grape St, Newark, NJ',     'jada@tmart.com'),
    (5, 'DC Parts',             'Damien Martin',  '(786)223-0004', '50 Guava Ave, Miami, FL',     'damien@dcparts.com');

insert into component (component_code, supplier_id, suppliers_code, description, stock_count) values
    ('12', 1, 'AUD-FL1',  'Audio Filter',       1000),
    ('13', 1, 'AC-DCCC0', 'AC-to-DC Converter', 2000),
    ('14', 2, 'CTL-CH5',  'Controller Chip',     300),
    ('15', 3, 'BAT-12V',  '12V Battery',         400),
    ('16', 4, 'CAB-12V',  '12V Cable',           500),
    ('17', 2, 'LCD-S14',  '14-inch LCD Screen',   60),
    ('18', 3, 'BTC-CH7',  'Bluetooth Chip',       700),
    ('19', 5, 'MCP-SZ3',  'Microphone',          8000);

insert into bdl_orders (order_num, staff_id, supplier_id, order_date, due_date, status) values
    (1111, 505, 1, '2025-10-01', '2025-10-15', 'C'),
    (1112, 505, 2, '2025-11-05', '2025-11-20', 'C'),
    (1113, 505, 1, '2026-01-10', '2026-01-25', 'P'),
    (1114, 505, 3, '2026-02-01', '2026-02-15', 'P'),
    (1115, 505, 1, '2026-02-15', '2026-03-01', 'P'),
    (1116, 505, 2, '2026-03-01', '2026-03-15', 'P'),
    (1117, 505, 4, '2026-03-20', '2026-04-05', 'P');

insert into order_line (order_num, line_num, component_code, qty_ordered, price, qty_received) values
    (1111, 1, '12', 1000,  500, 1000),
    (1111, 2, '13',  500, 1200,  500),
    (1112, 1, '13',  200, 1200,  200),
    (1112, 2, '14',  100, 2500,  100),
    (1113, 1, '15', 2000, 12000,  500),
    (1113, 2, '12', 1000,   500,  200),
    (1113, 3, '15',  300, 12000,    0),
    (1114, 1, '16',  150,  4500,   50),
    (1114, 2, '17',  200, 32000,  100),
    (1115, 1, '18',  500,  1500,  200),
    (1116, 1, '13',  100,  1200,    0);
 
insert into payment_method (payment_code, description) values
    ('CC',  'Credit/Debit Card'),
    ('DW',  'Digital Wallet'),
    ('EFT', 'Electronic Funds Transfer');

insert into customer (customer_id, name, contact_person, phone, address, email, activity) values
    (11, 'Company A', 'Anjani', '+1 317 123 4101', '121 Castle Highway', 'companya@gmail.com', 3.00),
    (22, 'Company B', 'Budi',   '+1 317 123 4102', '789 Dundas Highway', 'companyb@gmail.com', 5.40),
    (33, 'Company C', 'Charlie','+1 317 123 4103', '777 Us Highway',     'companyc@gmail.com', 1.00),
    (44, 'Company D', 'Dunkin', '+1 317 123 4104', '378 Land Highway',   'companyd@gmail.com', 4.00),
    (55, 'Company E', 'Faisal', '+1 317 123 4105', '497 Big Highway',    'companye@gmail.com', 4.00);

insert into sale (sale_num, sale_date, payment_code, status, customer_id, staff_id) values
    (1, '2025-06-01', 'CC',  'P', 11, 101),
    (2, '2025-06-04', 'CC',  'I', 22, 202),
    (3, '2025-07-09', 'DW',  'X', 33, 303),
    (4, '2025-08-02', 'DW',  'P', 44, 404),
    (5, '2025-08-06', 'EFT', 'S', 55, 505),
    (6, '2025-08-06', 'CC',  'S', 11, 202),
    (7, '2025-08-06', 'DW',  'S', 22, 303),
    (8, '2025-08-06', 'EFT', 'S', 33, 404),
    (9, '2025-08-06', 'CC',  'S', 44, 606);

insert into product (product_code, description, stock_count, restock_level, minimum_level, list_price, product_manual, assembly_program) values
    ('WMOS-21',   'Wireless Mouse 2021',       150, 200,  10,   20.00, 'foo'::bytea, 'foo'::bytea),
    ('MKEY-26',   'Mechanical Keyboard 2026',   80, 150,  10,   80.00, 'foo'::bytea, 'foo'::bytea),
    ('USBC-26',   'USB-C Hub 2026',             10, 300,  15,   49.99, 'foo'::bytea, 'foo'::bytea),
    ('MKEY-01',   'Mechanical Keyboard 2001',   80, 150,  10,   80.00, 'foo'::bytea, 'foo'::bytea),
    ('LAPTOP-25', 'Laptop 2025',                45, 100,  10,  999.99, 'foo'::bytea, 'foo'::bytea),
    ('HDMI-25',   'HDMI Cable 2025',             5, 100,  20,   15.99, 'foo'::bytea, 'foo'::bytea),
    ('WPAD-23',   'Wireless Charging Pad 2023',  8, 150,  25,   35.00, 'foo'::bytea, 'foo'::bytea),
    ('SPKR-24',   'Bluetooth Speaker 2024',      3, 100,  15,   59.99, 'foo'::bytea, 'foo'::bytea),
    ('WBCM-22',   'Webcam 2022',                 0,  80,  10,   45.00, 'foo'::bytea, 'foo'::bytea),
    ('HSET-24',   'Headset 2024',               20, 100,  15,   89.99, 'foo'::bytea, 'foo'::bytea);

insert into sale_line (sale_num, product_code, quantity, actual_price) values
    (1, 'WMOS-21',   15,  19.00),
    (2, 'MKEY-26',    2,  70.00),
    (3, 'USBC-26',    1,  48.99),
    (4, 'MKEY-01',   16,  70.00),
    (5, 'LAPTOP-25', 30, 948.99),
    (6, 'HDMI-25',   12,  14.99),
    (7, 'WPAD-23',    5,  33.00),
    (8, 'SPKR-24',    7,  57.50),
    (9, 'WBCM-22',    4,  43.00),
    (1, 'HSET-24',    6,  85.00);

insert into assembly (product_code, component_code, quantity) values
    ('WMOS-21',   '12', 15),
    ('MKEY-26',   '13',  2),
    ('USBC-26',   '14',  1),
    ('MKEY-01',   '15',  2),
    ('LAPTOP-25', '16',  1);

-- TABLE CHECKS

select * from assembly;
select * from order_line;
select * from sale_line;
select * from bdl_orders;
select * from sale;
select * from component;
select * from product;
select * from customer;
select * from supplier;
select * from staff;
select * from payment_method;

-- QUERIES

-- 1. Find products that are below their minimum stock level. Include the product code, description, stock count, and minimum stock level. 

select product_code,
       description,
       stock_count,
       minimum_level
from   product
where  stock_count < minimum_level;

/*
 
 product_code |          description          | stock_count | minimum_level
--------------+-------------------------------+-------------+---------------
 USBC-26      | USB-C Hub 2026                |          10 |            15
 HDMI-25      | HDMI Cable 2025               |           5 |            20
 WPAD-23      | Wireless Charging Pad 2023    |           8 |            25
 SPKR-24      | Bluetooth Speaker 2024        |           3 |            15
 WBCM-22      | Webcam 2022                   |           0 |            10

*/


-- 2. Show the number of “in progress” orders for each supplier, in alphabetical order of supplier name.
--    Include the supplier code, name, and number of orders.

select s.supplier_id,
       s.name,
       count(o.order_num) as num_in_progress_orders
from   supplier s
       left join bdl_orders o
              on s.supplier_id = o.supplier_id
             and o.status = 'P'
group  by s.supplier_id, s.name
order  by s.name;
 
/*
 
 supplier_id |       name          | num_in_progress_orders
-------------+---------------------+------------------------
           3 | Boston Technologies |          1
           1 | Chinese Parts       |          2
           5 | DC Parts            |          0
           4 | Tech Mart           |          1
           2 | Tech Shop           |          1

*/



-- 3. Show full details of the most recently shipped sale(s), without hard-coding the sale date into the query.

select *
from   sale
where  status    = 'S'
  and  sale_date = (select max(sale_date)
                    from   sale
                    where  status = 'S');
 
/*

 sale_num | sale_date  | payment_code | status | customer_id | staff_id
----------+------------+--------------+--------+-------------+----------
        5 | 2025-08-06 | EFT          | S      |          55 |      505
        6 | 2025-08-06 | CC           | S      |          11 |      202
        7 | 2025-08-06 | DW           | S      |          22 |      303
        8 | 2025-08-06 | EFT          | S      |          33 |      404
        9 | 2025-08-06 | CC           | S      |          44 |      606

*/



-- 4. What were the ten most popular products sold in 2025, in terms of number of units sold? List product
--    code, description, and popularity ranking (1–10), with the most popular first.

select product_code,
       description,
       total_units,
       rank() over (order by total_units desc) as popularity_rank
from  (
    select p.product_code,
           p.description,
           sum(sl.quantity) as total_units
    from   sale_line sl
           join product p on sl.product_code = p.product_code
           join sale    s on sl.sale_num     = s.sale_num
    where  extract(year from s.sale_date) = 2025
    group  by p.product_code, p.description
) ranked
order  by popularity_rank
limit  10;
 
/*
 
 product_code |        description          | total_units | popularity_rank
--------------+-----------------------------+-------------+-----------------
 LAPTOP-25    | Laptop 2025                 |          30 |               1
 MKEY-01      | Mechanical Keyboard 2001    |          16 |               2
 WMOS-21      | Wireless Mouse 2021         |          15 |               3
 HDMI-25      | HDMI Cable 2025             |          12 |               4
 SPKR-24      | Bluetooth Speaker 2024      |           7 |               5
 HSET-24      | Headset 2024                |           6 |               6
 WPAD-23      | Wireless Charging Pad 2023  |           5 |               7
 WBCM-22      | Webcam 2022                 |           4 |               8
 MKEY-26      | Mechanical Keyboard 2026    |           2 |               9
 USBC-26      | USB-C Hub 2026              |           1 |              10

*/




----------------------
-- END OF ASSIGNMENT
----------------------

















