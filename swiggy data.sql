select * from SwiggyData	

---data validation  
--check null
select
sum  (case when state is null then 1 else 0 end) as null_state,
sum  (case when city is null then 1 else 0 end) as null_city,
sum  (case when order_date is null then 1 else 0 end) as null_ordar_date,
sum  (case when Restaurant_Name is null then 1 else 0 end) as null_restaurant_name,
sum  (case when location is null then 1 else 0 end) as null_location,
sum  (case when category is null then 1 else 0 end) as null_category,
sum  (case when dish_name is null then 1 else 0 end) as null_dish_name,
sum  (case when price_inr is null then 1 else 0 end) as null_pric_inr,
sum  (case when rating is null then 1 else 0 end) as null_rating,
sum  (case when rating_count is null then 1 else 0 end) as null_rating_count
from SwiggyData

---blank or empty string
select *
from SwiggyData
where  state = ' '  or city =' ' or Order_Date=' ' or  Restaurant_Name=' ' or Location =' 'or Category=' ' or dish_name=' ' 

--duplicate_detection
select 
state,city,order_date,restaurant_name,location,category,dish_name,
price_inr,rating,rating_count, count(*) as cnt 
from SwiggyData
group by 
state,city,order_date,restaurant_name,location,category,dish_name,
price_inr,rating,rating_count
having count(*)>1;

--delete duplication 
with cte as (
select * ,ROW_NUMBER()over(
  partition by state,city,order_date,restaurant_name,location,category,dish_name,
price_inr,rating,rating_count
order by (select null)
) as rn 
from swiggydata
)
delete from cte where rn >1

--creating schema
--dimension table 
---date table 

create table dim_date(
    date_id int identity(1,1) primary key,
    full_date date, 
    year int,
    month int,
    month_name varchar(20), 
    quarter int,
    day int,
    week int
    )

-- dim_location 
create table dim_location(
location_id int identity (1,1) primary key,
state varchar(100),
city varchar(100),
location varchar(200)
)

--dim_restaurant 
create table dim_restaurant (
restaurant_id int identity (1,1) primary key,
restaurant_name varchar(200)
);

--dim_category 
create table dim_category (
category_id int identity (1,1) primary key,
category_name varchar(200)
);

--dim_dish
create table dim_dish (
dish_id int identity (1,1) primary key,
dish_name varchar(200)
);


select * from swiggydata

--fact_table 
create table fact_swiggy_orders(
  order_id int identity(1,1) primary key,
   

   date_id int,
   price_inr decimal(10,2),
   rating decimal(4,2),
   rating_count int,
   location_id int,
   restaurant_id int,
   category_id int,
   dish_id int,

   foreign key (date_id) references dim_date(date_id),
   foreign key (location_id) references dim_location(location_id),
   foreign key (restaurant_id) references dim_restaurant(restaurant_id),
   foreign key (category_id)  references dim_category(category_id),
   foreign key (dish_id)  references dim_dish(dish_id))

   select * from fact_swiggy_orders


   ---inssert data in table
   ---dim_date 
insert into dim_date (full_date, year,month,month_name,quarter,day,week)
select distinct
    order_date,
    year(order_date),
    month(order_Date),
    datename(month,order_Date),
    datepart(QUARTER,order_date),
    day(order_Date),
    datepart(week,order_date)
    from SwiggyData
    where Order_Date is not null;

    select * from dim_date


    --dim_location 
insert into dim_location(state,city,location)
    select distinct 
    state,
    city,
    location
from SwiggyData

select * from dim_location



--dim restaurant
 insert into dim_restaurant(restaurant_name)
 select distinct
 restaurant_name 
 from SwiggyData

 select * from dim_restaurant

 ---dim category 
 insert into dim_category(category_name)
 select distinct 
 category
 from SwiggyData

 select * from dim_category


 --dim dish 
 insert into dim_dish(dish_name)
 select distinct
 Dish_Name
 from SwiggyData

 select * from dim_dish

 --fact table 
 insert into fact_swiggy_orders
 (
    date_id,price_inr,rating,rating_count,location_id,restaurant_id,category_id,
    dish_id 
 )
select 
dd.date_id,
s.price_inr,
s.rating,
s.rating_count,

d1.location_id,
dr.restaurant_id,
dc.category_id,
dsh.dish_id
from SwiggyData s
JOIN dim_date dd 
    ON  dd.full_date=s.Order_Date

JOIN dim_location d1 
    ON d1.state =s.State
    and d1.city = s.City
    and d1.location=s.Location

JOIN dim_restaurant dr 
    ON  dr.restaurant_name = s.restaurant_name 

JOIN dim_category dc 
    ON  dc.category_name = s.category

JOIN dim_dish dsh 
    ON   dsh.dish_name=s.dish_name;


select * from fact_swiggy_orders f
join dim_date d on f.date_id = d.date_id
join dim_location i on f.location_id=i.location_id
join dim_restaurant r on f.restaurant_id=r.restaurant_id
join dim_category c on f.category_id=c.category_id
join dim_dish di on f.dish_id=di.dish_id;


--kpi's
--total_orders 
select count(*) as total_orders
from fact_swiggy_orders

--total revenue (inr million)
select format (sum(convert(float,price_inr))/1000000,'n2') + 'inr million'
as total_revenue
from fact_swiggy_orders

-- average dish price
select format (avg(convert(float,price_inr)),'n2') + 'inr '
as avg_dish_price
from fact_swiggy_orders

---average rating 
select avg(rating) as avg_rating
from fact_swiggy_orders

---deep-dive business analysis
--monthly_order_trend
select 
d.year,
d.month, 
d.month_name,
count(*) as total_orders
from fact_swiggy_orders f
join dim_date d
on f.date_id =d.date_id
group by d.year,
d.month, 
d.month_name
order by count(*) desc

--quarterly trend
select 
d.year,
d.quarter,
count(*) as total_orders
from fact_swiggy_orders f
join dim_date d
on f.date_id =d.date_id
group by d.year,
d.quarter
order by count(*) desc

--yearly trend 

select 
d.year,
count(*) as total_orders
from fact_swiggy_orders f
join dim_date d
on f.date_id =d.date_id
group by d.year
order by count(*) desc

--orders by day of week (mon-sun)
select 
    datename(weekday,d.full_date) as day_name,
    count(*) as total_orders
from fact_swiggy_orders f 
join dim_date d  on f.date_id = d.date_id
group by datename(weekday,d.full_date),datepart(weekday,d.full_date)
order by datename(weekday,d.full_date)

--- top 10 cities by order valume 
select top 10
l.city,
count(*) as total_orders from fact_swiggy_orders f
join dim_location l
on l.location_id=f.location_id
group by l.city
order by count(*) desc

---revenue countribution by state 
select l.state,
sum(f.price_inr) as total_revenue from fact_swiggy_orders f
join dim_location l on l.location_id =f.location_id
group by l.state
order by sum(f.price_inr) desc

--top 10 restaurant by orders 
select r.restaurant_name,
sum(f.price_inr) as total_revenue from fact_swiggy_orders f
join dim_restaurant r on r.restaurant_id =f.restaurant_id
group by  r.restaurant_name
order by sum(f.price_inr) desc

---top categories by valume
select
   c.category_name,
   count(*) as total_orders 
   from fact_swiggy_orders f
   join dim_category c
   on f.category_id=c.category_id
   group by c.category_name
   order by count(*) desc

 --most ordered dishes
 select
    d.dish_name,
    count(*) as order_count
    from fact_swiggy_orders f
    join dim_dish d
    on f.dish_id=d.dish_id
    group by d.dish_name
    order by count(*) desc

--- cuisine performance (order + avg rating)
select 
    c.category_name,
    count(*) as total_orders,
    avg(convert(float,f.rating)) as avg_rating
    from fact_swiggy_orders f
    join dim_category c on f.category_id = c.category_id
    group by c.category_name
    order by count(*) desc

    --- total order by price range

     price_range,
    COUNT(*) AS total_orders
FROM (
    SELECT 
        CASE 
            WHEN CONVERT(float, price_inr) < 100 THEN 'under 100'
            WHEN CONVERT(float, price_inr) BETWEEN 100 AND 199 THEN '100 - 199'
            WHEN CONVERT(float, price_inr) BETWEEN 200 AND 299 THEN '200 - 299'
            WHEN CONVERT(float, price_inr) BETWEEN 300 AND 499 THEN '300 - 499'
            ELSE '500+'
        END AS price_range
    FROM fact_swiggy_orders
)  t
GROUP BY price_range
ORDER BY total_orders DESC;

--rating count distribution (1-5)
select 
    rating,
    count(*) as rating_count
 from fact_swiggy_orders  
 group by rating 
 order by count(*) desc