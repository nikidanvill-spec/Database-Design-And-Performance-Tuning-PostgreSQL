---------------------------------------------------------------------
-- Assignment 2  :  Database Administration

-- Names         : Nikita Danvill (8887029)

-- Paper         : DATA403

-- Lecturer      : Dr. Nigel Stanger

-- Institution   : University of Otago

-- Due Date      : 14 May 2026
----------------------------------------------------------------------

--##############################################
-- Section (3.3): Activity Recalculation Trigger
--##############################################

-----------------------------------------------------------------------

-- Helper function

create or replace function recalc_customer_activity(p_customer_id integer)
returns void as $$
begin
    update customer
    set activity = (
        select count(s.sale_num)/4.0
        from sale_head s
        where s.customer_id = p_customer_id
        and s.status = 'S'
        and s.sale_date >= date_trunc('year', current_date - interval '1 year')
        and s.sale_date < date_trunc('year', current_date)
    )
    where customer_id = p_customer_id;
end;
$$ language plpgsql;

-- Trigger function

create or replace function activity_trigger()
returns trigger as $$
begin
    if TG_OP = 'DELETE' then
        perform recalc_customer_activity(Old.customer_id);

    elsif TG_OP = 'INSERT' then
        perform recalc_customer_activity(New.customer_id);

    elsif TG_OP = 'UPDATE' then
        perform recalc_customer_activity(New.customer_id);
        if Old.customer_id <> New.customer_id then
            perform recalc_customer_activity(Old.customer_id);
        end if;
    end if;

    return New;
end;
$$ language plpgsql;

-- Trigger

create or replace trigger activity_recalculate
after insert or update of customer_id, status, sale_date 
or delete on sale_head
for each row
execute function activity_trigger();

-- see result
select customer_id, name, activity
from customer
where customer_id in (560, 487, 517, 1919, 314, 230)
order by name;

-- inserting 1 sale to Gigatron
insert into sale_head 
(sale_num, sale_date, payment_method, status, staff_id, customer_id)
values (111111, '2025-02-01', 'CC', 'S', 1, 560);

-- see result
select customer_id, name, activity
from customer
where customer_id in (560, 487, 517, 1919, 314, 230)
order by name; -- Gigatron activity changed from 4.25 to 4.5

-- update status sale to 'X'
update sale_head 
set status = 'X' 
where sale_num = 111111;

-- see result
select customer_id, name, activity
from customer
where customer_id in (560, 487, 517, 1919, 314, 230)
order by name; -- Gigatron activity changed back from 4.5 to 4.25

-- deleting the previos sale from Gigatron
delete from sale_head where sale_num = 111111;

-- see result
select customer_id, name, activity
from customer
where customer_id in (560, 487, 517, 1919, 314, 230)
order by name; -- Gigatron activity remain 4.25