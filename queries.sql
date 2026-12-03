-- ============================================================================
-- Amazon Brazil (Olist) SQL Case Study
-- 14 business questions on the Olist Brazilian e-commerce dataset
-- Author: Srinath Raju Putta
-- Written for MySQL 8 (database: amazon)
-- Full write-up with results and business insights: SQL_Case_Study.pdf
-- ============================================================================

use amazon;


-- Q1. Total orders fulfilled by each seller state
-- Technique: correlated subquery
select st.seller_state,
    (select count(distinct oi.order_id)
     from order_items oi
     join sellers s2 on oi.seller_id = s2.seller_id
     where s2.seller_state = st.seller_state) as num_orders
from (select distinct seller_state from sellers) st
order by num_orders desc;


-- Q2. Cumulative revenue per product category over time
-- Technique: window function (running total)
select
    pc.product_category_name_english,
    o.order_purchase_timestamp,
    oi.price,
    sum(oi.price) over (
        partition by pc.product_category_name_english
        order by o.order_purchase_timestamp asc
    ) as cumulative_revenue
from product_category_name_translation as pc
join products as p using (product_category_name)
join order_items as oi using (product_id)
join orders as o using (order_id)
order by pc.product_category_name_english, o.order_purchase_timestamp;


-- Q3. Most-used payment method and average order value per type
-- Technique: CTE (order totals are built first, so multi-item orders are not double-counted)
with order_totals as (
    select o.order_id, sum(oi.price) as order_value
    from orders as o
    join order_items as oi using (order_id)
    group by o.order_id
)
select
    op.payment_type,
    count(distinct op.order_id) as num_orders,
    round(avg(ot.order_value), 2) as avg_order_value
from order_payments as op
join order_totals as ot using (order_id)
group by op.payment_type
order by num_orders desc;


-- Q4. Customer who has spent the most across all their orders
-- Technique: CTE + RANK (so a tie at the top is not dropped)
with customer_spend as (
    select c.customer_unique_id, sum(oi.price) as total_spent
    from customers as c
    join orders as o using (customer_id)
    join order_items as oi using (order_id)
    group by c.customer_unique_id
),
ranked as (
    select customer_unique_id, total_spent,
           rank() over (order by total_spent desc) as spend_rank
    from customer_spend
)
select customer_unique_id, total_spent
from ranked
where spend_rank = 1;


-- Q5. Average review score per product category
-- Technique: correlated subquery (one value per category)
select
    pcnt.product_category_name_english,
    (select round(avg(o_r.review_score), 2)
     from order_items as oi2
     join order_reviews as o_r on oi2.order_id = o_r.order_id
     join products as p2 on oi2.product_id = p2.product_id
     where p2.product_category_name = pcnt.product_category_name
    ) as avg_review_score
from product_category_name_translation as pcnt
order by avg_review_score desc;


-- Q6. Total orders per customer, broken down by state
-- Technique: join + group by
select
    c.customer_unique_id,
    c.customer_state,
    count(o.order_id) as num_orders
from orders as o
join customers as c using (customer_id)
group by c.customer_unique_id, c.customer_state
order by c.customer_state, num_orders desc;


-- Q7. Sellers who registered but never fulfilled an order
-- Technique: NOT EXISTS (anti-join)
select seller_id, seller_city, seller_state
from sellers as s
where not exists (
    select 1 from order_items as oi where oi.seller_id = s.seller_id
);


-- Q8. Top 5 product categories by total revenue
-- Technique: CTE + RANK (ties at the cut-off are kept)
with category_revenue as (
    select pc.product_category_name_english, round(sum(oi.price), 2) as revenue
    from product_category_name_translation as pc
    join products as p using (product_category_name)
    join order_items as oi using (product_id)
    group by pc.product_category_name_english
),
ranked as (
    select product_category_name_english, revenue,
           rank() over (order by revenue desc) as revenue_rank
    from category_revenue
)
select product_category_name_english, revenue, revenue_rank
from ranked
where revenue_rank <= 5;


-- Q9. Median delivery time (days) between order placement and delivery
-- Technique: CTE + ROW_NUMBER / COUNT OVER (MySQL has no MEDIAN function)
with delivery_days as (
    select timestampdiff(second, order_purchase_timestamp, order_delivered_customer_date) / 86400 as days
    from orders
    where order_delivered_customer_date is not null
),
ranked as (
    select days,
           row_number() over (order by days) as rn,
           count(*) over () as total_rows
    from delivery_days
)
select round(avg(days), 2) as median_days
from ranked
where rn in ((total_rows + 1) div 2, (total_rows + 2) div 2);


-- Q10. Products that have never been ordered
-- Technique: NOT EXISTS (anti-join)
select p.product_id, p.product_category_name
from products as p
where not exists (
    select 1 from order_items as oi where oi.product_id = p.product_id
);


-- Q11. Sellers who have fulfilled more orders than the platform average
-- Technique: CTE + AVG OVER (each seller compared with the average in one pass)
with seller_orders as (
    select s.seller_id, count(distinct oi.order_id) as num_orders
    from sellers as s
    join order_items as oi using (seller_id)
    group by s.seller_id
),
with_avg as (
    select seller_id, num_orders,
           avg(num_orders) over () as platform_avg
    from seller_orders
)
select seller_id, num_orders
from with_avg
where num_orders > platform_avg;


-- Q12. States with the highest average review score for delivered orders
-- Technique: join + group by, filtered to delivered orders
select c.customer_state, round(avg(r.review_score), 2) as avg_score, count(*) as n
from orders as o
join customers as c using (customer_id)
join order_reviews as r using (order_id)
where o.order_status = 'delivered'
group by c.customer_state
order by avg_score desc;


-- Q13. Customers who placed orders but never left a review
-- Technique: NOT EXISTS at order level, counted at customer level
select count(distinct c.customer_unique_id) as customers_with_unreviewed_orders
from orders as o
join customers as c using (customer_id)
where not exists (
    select 1 from order_reviews as r where r.order_id = o.order_id
);


-- Q14. Month with the highest number of orders placed
-- Technique: group by on a year-month label
select date_format(order_purchase_timestamp, '%Y-%m') as order_month,
       count(*) as num_orders
from orders
group by order_month
order by num_orders desc
limit 5;
