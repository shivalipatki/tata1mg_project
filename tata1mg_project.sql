use tata1mg_db;
/*Q1 · Last month at a glance
Neha Kapoor
Analytics Manager
“Before you touch anything big, get a feel for the business. How did we do last month?”
YOUR TASK-For October 2026, find total orders, delivered orders, revenue and average order value (AOV).
Hint: Revenue counts only orders with status Delivered.
TABLES: orders
SQL SKILLS: COUNT, SUM, AVG, Date filter*/

-- for oct 2026
#total orders 
select count(*) as total_orders
from orders
where year(order_datetime)=2026 and month(order_datetime)=10;

#total delivered orders
select count(order_id) as delivered_orders from orders 
where order_status='Delivered'
and year(order_datetime)=2026 and month(order_datetime)=10;

#revenue from delivered orders
select sum(order_value) as revenue from orders 
where order_status='Delivered'
and year(order_datetime)=2026 and month(order_datetime)=10;

# AOV
select round(sum(order_value)/count(order_id),2) as average_order_value 
from orders
where year(order_datetime)=2026 and month(order_datetime)=10;

/*Q2 · Where our orders come from
Rahul Mehta
Head of Pharmacy Ops
“I’m planning warehouse capacity for next year. Which cities actually drive our orders?”
YOUR TASK-List the top 10 cities by number of orders, with each city’s % share of all orders.
Hint: An order’s city comes through its customer.
TABLES: orders, customers, cities
SQL SKILLS: JOIN, GROUP BY, SUM() OVER ()*/

# top 10 cities by total orders,% share of each city to the total
select cities.city_name,
count(orders.order_id) as total_orders,
concat(round(count(orders.order_id)/(select count(order_id) from orders) *100,2),"%")
from cities join customers
on cities.city_id=customers.city_id
join orders
on customers.customer_id=orders.customer_id
group by cities.city_name
order by total_orders desc
Limit 10;

/*Q3 • The 60-minute promise
Vikram Rao,Head of Express Delivery
“Social media is full of ‘30-minute delivery took 2 hours’. 
Is it everywhere, or one city?”
YOUR TASK-For each express city, find the % of express orders delivered after 60 minutes.
Hint: Minutes taken = order time to delivered time.
TABLES: orders, customers, cities
SQL SKILLS: TIMESTAMPDIFF, CTE, Conditional SUM*/

WITH cte1 AS (
    SELECT
        cities.city_name,
        TIMESTAMPDIFF(MINUTE, orders.order_datetime, orders.delivered_datetime) AS minutes_taken
    FROM cities
    JOIN customers USING (city_id)
    JOIN orders USING (customer_id)
    WHERE orders.delivery_type = 'Express'
)
SELECT
    city_name,
    ROUND(SUM(minutes_taken > 60) / COUNT(minutes_taken) * 100, 2) AS percentage_of_late_express_orders
FROM cte1
GROUP BY city_name
order by  percentage_of_late_express_orders desc;

/*Q4 • National spike or regional?
Sneha Iyer
Category Manager, Fever & Cold
“Paracetamol and ORS flew off the shelves this season. Was that all of India, or one region?”
YOUR TASK-Compare Fever & Cold sales in Sep–Oct 2026 with Sep–Oct 2025, by region, with YoY growth %.
Hint: Count only fulfilled items on delivered orders.
TABLES: orders, order_items, products, customers, cities
SQL SKILLS: CASE inside SUM, CTE, YEAR() / MONTH()*/

WITH cte1 AS (
    SELECT
        cities.region,
        orders.order_datetime,
        (order_items.quantity * order_items.unit_price) AS sales
    FROM cities
    JOIN customers USING (city_id)
    JOIN orders USING (customer_id)
    JOIN order_items USING (order_id)
    JOIN products USING (product_id)
    WHERE products.category = 'Fever & Cold'
      AND order_items.item_status = 'fulfilled'
      AND orders.order_status = 'delivered'
),
cte2025 AS (
    SELECT
        region,
        SUM(sales) AS sales_25
    FROM cte1
    WHERE order_datetime >= '2025-09-01'
      AND order_datetime <= '2025-10-31'
    GROUP BY region
),
cte2026 AS (
    SELECT
        region,
        SUM(sales) AS sales_26
    FROM cte1
    WHERE order_datetime >= '2026-09-01'
      AND order_datetime <= '2026-10-31'
    GROUP BY region
)
SELECT
    cte2025.region,
    cte2025.sales_25,
    cte2026.sales_26,
    ROUND(((cte2026.sales_26 - cte2025.sales_25) / cte2025.sales_25) * 100, 2) AS yoy
FROM cte2025
JOIN cte2026 USING (region)
ORDER BY yoy DESC;


/*Q4 • SOLUTION
National spike or regional?*/
WITH season AS (
    SELECT c.region,
           SUM(CASE WHEN YEAR(o.order_datetime) = 2025
                    THEN oi.quantity * oi.unit_price ELSE 0 END)
               AS sales_2025,
           SUM(CASE WHEN YEAR(o.order_datetime) = 2026
                    THEN oi.quantity * oi.unit_price ELSE 0 END)
               AS sales_2026
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN products p     ON p.product_id = oi.product_id
    JOIN customers cu   ON cu.customer_id = o.customer_id
    JOIN cities c       ON c.city_id = cu.city_id
    WHERE p.category = 'Fever & Cold'
      AND oi.item_status = 'Fulfilled'
      AND o.order_status = 'Delivered'
      AND MONTH(o.order_datetime) IN (9, 10)
    GROUP BY c.region
)
SELECT region, sales_2025, sales_2026,
       ROUND(100 * (sales_2026 - sales_2025) / sales_2025, 1)
           AS yoy_growth_percentage
FROM season
ORDER BY yoy_growth_percentage DESC;

/*Q5 • Tracking the dengue wave
Dr. Arjun Malhotra
Head of Diagnostics
“Our North India labs got flooded with dengue tests. Where did it spread, and how fast?”
YOUR TASK-Count fever-panel test bookings per city per week since Aug 2026. Flag weeks that jumped more than 50% over the previous week.
Hint: Ignore tiny weeks: at least 15 bookings.*/
WITH weekly_bookings AS (
    SELECT
        c.city_name,
        YEARWEEK(lb.booking_datetime, 1) AS yr_week,
        COUNT(*) AS bookings_count
    FROM lab_bookings lb
    JOIN lab_tests lt
        ON lb.test_id = lt.test_id
    JOIN phlebotomists p
        ON lb.phlebotomist_id = p.phlebotomist_id
    JOIN cities c
        ON p.city_id = c.city_id
    WHERE lt.test_category = 'Fever Panel'
      AND lb.booking_datetime >= '2026-08-01'
    GROUP BY
        c.city_name,
        YEARWEEK(lb.booking_datetime, 1)
    HAVING COUNT(*) >= 15
),
weekly_growth AS (
    SELECT
        city_name,
        yr_week,
        bookings_count,
        LAG(bookings_count) OVER (
            PARTITION BY city_name
            ORDER BY yr_week
        ) AS prev_week_bookings,
        ROUND(
            (
                (bookings_count - LAG(bookings_count) OVER (
                    PARTITION BY city_name
                    ORDER BY yr_week
                ))
                / LAG(bookings_count) OVER (
                    PARTITION BY city_name
                    ORDER BY yr_week
                )
            ) * 100,
            1
        ) AS pct_change
    FROM weekly_bookings
)
SELECT
    city_name,
    yr_week,
    bookings_count,
    prev_week_bookings,
    pct_change,
    CASE
        WHEN pct_change > 50 THEN 'Spike (>50%)'
        ELSE 'Normal'
    END AS spike_flag
FROM weekly_growth
ORDER BY
    city_name,
    yr_week;
-- (Note: If you want to filter specifically to Dengue rather than the entire `'Fever Panel'` category—which also includes CBC, Malaria Antigen, and Typhoid—you can add `AND lt.test_name LIKE '%Dengue%'`.)*[cite: 8, 9]
    
    DESCRIBE lab_tests;
SELECT * FROM lab_tests LIMIT 10;