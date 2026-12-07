-- =====================================================================
-- Pizza Restaurant POS Analysis (2015)
-- Author: Darshal Thumar
-- Data: Maven Analytics "Pizza Place Sales" (public dataset)
--       4 tables: orders, order_details, pizzas, pizza_types
-- Purpose: Find demand patterns, revenue drivers and slow sellers
--          to support a lunch-rush staffing and prep recommendation.
-- =====================================================================

USE pizza_case;

USE pizza_case;


-- ---------------------------------------------------------------------
-- SECTION 1: Data checks (row counts)
-- ---------------------------------------------------------------------

-- Q: Did every table load completely?
-- Result: orders 21,350 | order_details 48,620 | pizzas 96 | pizza_types 32
-- Insight: Confirms the full year loaded before any analysis.
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL SELECT 'order_details', COUNT(*) FROM order_details
UNION ALL SELECT 'pizzas', COUNT(*) FROM pizzas
UNION ALL SELECT 'pizza_types', COUNT(*) FROM pizza_types;


-- ---------------------------------------------------------------------
-- SECTION 2: Volume and averages
-- ---------------------------------------------------------------------

-- Q: How many orders did we take in 2015?
-- Result: 21,350
-- Insight: Use COUNT(*) for orders. Summing order_id gave 228 million,
--          a lesson in sanity-checking every number.
SELECT COUNT(*) AS total_orders
FROM orders;

-- Q: How many days were we open?
-- Result: 358 (7 days closed)
-- Insight: Averages must divide by days open, not 365.
SELECT COUNT(DISTINCT order_date) AS days_open
FROM orders;

-- Q: How many orders do we get per day, on average?
-- Result: 59.6
SELECT ROUND(COUNT(*) / COUNT(DISTINCT order_date), 1) AS avg_orders_per_day
FROM orders;

-- Q: How many pizzas did we sell in total?
-- Result: 49,574
SELECT SUM(quantity) AS total_pizzas_sold
FROM order_details;

-- Q: How many pizzas are in an average order?
-- Result: 2.32
-- Insight: Most orders are for groups; every order puts 2+ pizzas on the kitchen.
SELECT ROUND(
    (SELECT SUM(quantity) FROM order_details) /
    (SELECT COUNT(*) FROM orders), 2) AS pizzas_per_order;

-- Q: What are our cheapest, most expensive and average menu prices?
-- Result: $9.75 | $35.95 | $16.44
-- Insight: This is the MENU average; what customers actually pay is in Section 3.
SELECT MIN(price) AS min_price,
       MAX(price) AS max_price,
       ROUND(AVG(price), 2) AS avg_menu_price
FROM pizzas;


-- ---------------------------------------------------------------------
-- SECTION 3: Revenue (JOINs)
-- ---------------------------------------------------------------------

-- Q: What was total revenue for 2015?
-- Result: $817,860.05
-- Insight: Baseline for all revenue shares (e.g. lunch = 27%).
SELECT SUM(d.quantity * p.price) AS total_revenue
FROM order_details d
JOIN pizzas p ON d.pizza_id = p.pizza_id;

-- Q: What is our average order value?
-- Result: $38.31
-- Insight: COUNT(DISTINCT order_id) is essential; COUNT(*) would count
--          order lines and give a wrong (but believable) $16.82.
SELECT ROUND(SUM(d.quantity * p.price) / COUNT(DISTINCT d.order_id), 2) AS avg_order_value
FROM order_details d
JOIN pizzas p ON d.pizza_id = p.pizza_id;

-- Q: What do customers actually pay per pizza?
-- Result: $16.50 (vs $16.44 menu average)
-- Insight: Customers lean slightly toward pricier items, mainly larges.
SELECT ROUND(SUM(d.quantity * p.price) / SUM(d.quantity), 2) AS avg_selling_price
FROM order_details d
JOIN pizzas p ON d.pizza_id = p.pizza_id;

-- Q: How much revenue does each category bring in?
-- Result: Classic $220,053 | Supreme $208,197 | Chicken $195,920 | Veggie $193,690
-- Insight: Categories are balanced (24-27% each); cut items, not categories.
SELECT pt.category,
       SUM(d.quantity * p.price) AS revenue
FROM order_details d
JOIN pizzas p       ON d.pizza_id = p.pizza_id
JOIN pizza_types pt ON p.pizza_type_id = pt.pizza_type_id
GROUP BY pt.category
ORDER BY revenue DESC;

-- Q: How much revenue does each size bring in?
-- Result: L 45.9% | M 30.5% | S 21.8% | XL 1.7% | XXL 0.1% ($1,007 all year)
-- Insight: Larges drive almost half of revenue; XXL barely earns its place.
SELECT p.size,
       SUM(d.quantity * p.price) AS revenue,
       ROUND(100 * SUM(d.quantity * p.price) / 817860.05, 1) AS pct_of_revenue
FROM order_details d
JOIN pizzas p ON d.pizza_id = p.pizza_id
GROUP BY p.size
ORDER BY revenue DESC;


-- ---------------------------------------------------------------------
-- SECTION 4: Demand patterns (hour, weekday, CASE segments)
-- ---------------------------------------------------------------------

-- Q: What are our busiest hours?
-- Result: 12 PM 2,520 | 1 PM 2,455 | 6 PM 2,399 | 5 PM 2,336 | 7 PM 2,009
-- Insight: 12-2 PM and 5-8 PM handle 55% of all orders in just 5 hours.
SELECT HOUR(order_time) AS order_hour,
       COUNT(*) AS num_orders
FROM orders
GROUP BY order_hour
ORDER BY num_orders DESC;

-- Q: Which weekdays are busiest, fairly compared (per day open)?
-- Result: Friday 70.8 ... Sunday 50.5 orders per day open
-- Insight: Raw totals mislead (Friday had 2 closed days, Monday 4);
--          normalized, Friday is ~40% busier than Sunday.
SELECT DAYNAME(order_date) AS order_day,
       COUNT(DISTINCT order_date) AS days_open,
       COUNT(*) AS num_orders,
       ROUND(COUNT(*) / COUNT(DISTINCT order_date), 1) AS orders_per_day_open
FROM orders
GROUP BY order_day
ORDER BY orders_per_day_open DESC;

-- Q: Which hours of the day bring in the most revenue?
-- Result: 12 PM $111,878 | 1 PM $106,066 | 6 PM $89,297 | 5 PM $86,237
-- Insight: 12-2 PM brings in $217,944, about 27% of annual revenue.
SELECT HOUR(o.order_time) AS order_hour,
       SUM(d.quantity * p.price) AS revenue
FROM order_details d
JOIN pizzas p ON d.pizza_id = p.pizza_id
JOIN orders o ON d.order_id = o.order_id
GROUP BY order_hour
ORDER BY revenue DESC;

-- Q: How are orders and revenue split across parts of the day?
-- Result: Off-peak $351,753 (43.0%) | Dinner $248,163 (30.3%) | Lunch $217,944 (26.6%)
-- Insight: Off-peak covers ~10 hours; per hour, lunch earns ~3x off-peak.
SELECT CASE
           WHEN HOUR(o.order_time) BETWEEN 12 AND 13 THEN 'Lunch'
           WHEN HOUR(o.order_time) BETWEEN 17 AND 19 THEN 'Dinner'
           ELSE 'Off-peak'
       END AS day_part,
       COUNT(DISTINCT o.order_id) AS num_orders,
       ROUND(SUM(d.quantity * p.price), 2) AS revenue,
       ROUND(100 * SUM(d.quantity * p.price) / 817860.05, 1) AS pct_of_revenue
FROM orders o
JOIN order_details d ON o.order_id = d.order_id
JOIN pizzas p        ON d.pizza_id = p.pizza_id
GROUP BY day_part
ORDER BY revenue DESC;

-- Q: Weekday vs weekend: how many orders per day open?
-- Result: Weekday 61.3 (254 days) | Weekend 55.6 (104 days)
-- Insight: Overall gap is small; the big difference is at lunch (next query).
-- Note: In MySQL, DAYOFWEEK returns 1 = Sunday, 7 = Saturday.
SELECT CASE
           WHEN DAYOFWEEK(order_date) IN (1, 7) THEN 'Weekend'
           ELSE 'Weekday'
       END AS day_type,
       COUNT(*) AS num_orders,
       COUNT(DISTINCT order_date) AS days_open,
       ROUND(COUNT(*) / COUNT(DISTINCT order_date), 1) AS orders_per_day
FROM orders
GROUP BY day_type;

-- Q: Orders per day open, by weekday/weekend AND part of day
-- Result: Weekday lunch 15.8 vs weekend lunch 9.2 (about 72% more on weekdays);
--         weekend dinner 19.3 vs weekday dinner 18.6
-- Insight: Weekday lunch is the real rush; on weekends the peak moves to dinner,
--          so staff should be moved, not just cut.
SELECT CASE
           WHEN DAYOFWEEK(order_date) IN (1, 7) THEN 'Weekend'
           ELSE 'Weekday'
       END AS day_type,
       CASE
           WHEN HOUR(order_time) BETWEEN 12 AND 13 THEN 'Lunch'
           WHEN HOUR(order_time) BETWEEN 17 AND 19 THEN 'Dinner'
           ELSE 'Off-peak'
       END AS day_part,
       ROUND(COUNT(*) / COUNT(DISTINCT order_date), 1) AS orders_per_day
FROM orders
GROUP BY day_type, day_part
ORDER BY day_type, day_part;


-- ---------------------------------------------------------------------
-- SECTION 5: Product performance
-- ---------------------------------------------------------------------

-- Q: What are our top 5 best-selling items by units?
-- Result: big_meat_s 1,914 | thai_ckn_l 1,410 | five_cheese_l 1,409 | four_cheese_l 1,316 | classic_dlx_m 1,181
SELECT pizza_id,
       SUM(quantity) AS pizzas_sold
FROM order_details
GROUP BY pizza_id
ORDER BY pizzas_sold DESC
LIMIT 5;

-- Q: What are our 5 weakest items by units?
-- Result: the_greek_xxl 28 | green_garden_l 95 | ckn_alfredo_s 96 | calabrese_s 99 | mexicana_s 162
-- Insight: 4 items sell under 120 a year; Greek XXL sold about twice a month.
SELECT pizza_id,
       SUM(quantity) AS pizzas_sold
FROM order_details
GROUP BY pizza_id
ORDER BY pizzas_sold ASC
LIMIT 5;

-- Q: Which 5 pizzas earn the most revenue?
-- Result: Thai Chicken $43,434 | BBQ Chicken $42,768 | California Chicken $41,410 |
--         Classic Deluxe $38,181 | Spicy Italian $34,831
-- Insight: Popularity isn't profitability; the unit bestseller (Big Meat S)
--          isn't a top-5 earner.
SELECT pt.name,
       SUM(d.quantity * p.price) AS revenue
FROM order_details d
JOIN pizzas p       ON d.pizza_id = p.pizza_id
JOIN pizza_types pt ON p.pizza_type_id = pt.pizza_type_id
GROUP BY pt.name
ORDER BY revenue DESC
LIMIT 5;

-- Q: How big are our orders?
-- Result: Small group (2-3) 9,359 | Single 8,111 | Large group (4+) 3,880
-- Insight: 62% of orders are for 2+ people.
SELECT CASE
           WHEN pizzas = 1 THEN 'Single'
           WHEN pizzas <= 3 THEN 'Small group'
           ELSE 'Large group'
       END AS order_size,
       COUNT(*) AS num_orders
FROM (SELECT order_id, SUM(quantity) AS pizzas
      FROM order_details
      GROUP BY order_id) AS t
GROUP BY order_size
ORDER BY num_orders DESC;


-- ---------------------------------------------------------------------
-- SECTION 6: Subqueries and CTEs (daily revenue, best days)
-- ---------------------------------------------------------------------

-- Q: How many menu items cost more than the average menu price?
-- Result: 47 of 96
SELECT COUNT(*) AS items_above_avg
FROM pizzas
WHERE price > (SELECT AVG(price) FROM pizzas);

-- Q: On how many days did we beat our average daily order count?
-- Result: 167 of 358 days
-- Insight: Fewer than half; a handful of very busy days lift the average.
SELECT COUNT(*) AS days_above_avg
FROM (SELECT order_date, COUNT(*) AS num_orders
      FROM orders
      GROUP BY order_date) AS daily
WHERE num_orders > (SELECT COUNT(*) / COUNT(DISTINCT order_date) FROM orders);

-- Q: What are our average, best and worst daily revenue?
-- Result: $2,284.53 | $4,422.45 | $1,259.25
-- Insight: The best day earned 3.5x the worst; a wide swing to staff for.
WITH daily_revenue AS (
    SELECT o.order_date,
           SUM(d.quantity * p.price) AS revenue
    FROM orders o
    JOIN order_details d ON o.order_id = d.order_id
    JOIN pizzas p        ON d.pizza_id = p.pizza_id
    GROUP BY o.order_date
)
SELECT ROUND(AVG(revenue), 2) AS avg_daily,
       ROUND(MAX(revenue), 2) AS best_day,
       ROUND(MIN(revenue), 2) AS worst_day
FROM daily_revenue;

-- Q: What were our 3 best revenue days?
-- Result: 2015-11-27 $4,422.45 | 2015-11-26 $4,405.95 | 2015-10-15 $4,320.20
-- Insight: The top two are US Thanksgiving and the day after. Demand follows
--          the holiday, not the date (Thanksgiving 2016 = Nov 24), so forecasts
--          should use a holiday calendar. One year of data only.
WITH daily_revenue AS (
    SELECT o.order_date,
           SUM(d.quantity * p.price) AS revenue
    FROM orders o
    JOIN order_details d ON o.order_id = d.order_id
    JOIN pizzas p        ON d.pizza_id = p.pizza_id
    GROUP BY o.order_date
)
SELECT order_date,
       ROUND(revenue, 2) AS revenue
FROM daily_revenue
ORDER BY revenue DESC
LIMIT 3;


-- ---------------------------------------------------------------------
-- SECTION 7: Impact model inputs
-- ---------------------------------------------------------------------

-- Q: Lunch (12-2 PM) revenue, pizzas and days, weekday vs weekend
-- Result: Weekday $173,200.90, 10,469 pizzas, 254 days (41.2/day)
--         Weekend $44,742.70, 2,720 pizzas, 104 days (26.2/day)
-- Insight: Feeds the impact model; weekday lunch carries ~57% more pizzas.
SELECT CASE
           WHEN DAYOFWEEK(o.order_date) IN (1, 7) THEN 'Weekend'
           ELSE 'Weekday'
       END AS day_type,
       ROUND(SUM(d.quantity * p.price), 2) AS lunch_revenue,
       SUM(d.quantity) AS lunch_pizzas,
       COUNT(DISTINCT o.order_date) AS days,
       ROUND(SUM(d.quantity) / COUNT(DISTINCT o.order_date), 1) AS pizzas_per_day
FROM orders o
JOIN order_details d ON o.order_id = d.order_id
JOIN pizzas p        ON d.pizza_id = p.pizza_id
WHERE HOUR(o.order_time) BETWEEN 12 AND 13
GROUP BY day_type;

-- Q: How much revenue do the 4 slow sellers bring in?
-- Result: $5,367.10 (0.66% of revenue)
-- Insight: Worst-case revenue at risk if all 4 were removed; each should be
--          reviewed, not cut automatically.
SELECT ROUND(SUM(d.quantity * p.price), 2) AS slow_seller_revenue
FROM order_details d
JOIN pizzas p ON d.pizza_id = p.pizza_id
WHERE d.pizza_id IN ('the_greek_xxl', 'green_garden_l', 'ckn_alfredo_s', 'calabrese_s');

-- =====================================================================
-- End of analysis
-- =====================================================================