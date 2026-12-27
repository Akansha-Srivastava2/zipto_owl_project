-- setup: clean. App times are IST; 'Z' times are UTC (+5:30). One row per order_id.
CREATE TABLE orders AS SELECT * FROM read_csv('orders_1.csv', all_varchar=true);
CREATE TABLE customers AS SELECT * FROM read_csv('customers.csv');
CREATE TABLE experiment_assignment AS SELECT * FROM read_csv('experiment_assignment.csv');
CREATE TABLE stores AS SELECT * FROM read_csv('stores.csv');
CREATE TABLE riders AS SELECT * FROM read_csv('riders.csv');
CREATE TABLE cost_rider_by_hour AS SELECT * FROM read_csv('cost_rider_by_hour.csv');
CREATE TABLE clean AS
SELECT order_id, customer_id, store_id, status,
 CASE lower(trim(city)) WHEN 'bombay' THEN 'Mumbai' WHEN 'mumbai' THEN 'Mumbai' WHEN 'gurgaon' THEN 'Gurugram' WHEN 'gurugram' THEN 'Gurugram'
  WHEN 'hyd' THEN 'Hyderabad' WHEN 'hyderabad' THEN 'Hyderabad' ELSE 'Bengaluru' END AS city,
 CASE WHEN created_at LIKE '%Z' THEN strptime(created_at,'%Y-%m-%dT%H:%M:%SZ') + INTERVAL 330 MINUTE ELSE created_at::TIMESTAMP END AS created_at,
 gmv::DOUBLE gmv, discount::DOUBLE discount, delivery_fee::DOUBLE delivery_fee, promised_minutes::INT promised_minutes, delivered_minutes::DOUBLE delivered_minutes
FROM orders WHERE is_test='False'
QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY source_system)=1;
CREATE TABLE delivered_orders AS SELECT c.*, coalesce(-r.gmv,0) refund, created_at>=TIMESTAMP '2026-09-28' AS live, hour(created_at)<4 AS night
FROM clean c LEFT JOIN (SELECT left(order_id,length(order_id)-2) id, gmv FROM clean WHERE status='REFUNDED') r ON r.id=c.order_id
WHERE c.status='DELIVERED';
-- Q1
SELECT count(*) delivered FROM delivered_orders;
-- Q2
SELECT city, round(sum(gmv-refund),2) net_gmv FROM delivered_orders WHERE live GROUP BY 1 ORDER BY 2 DESC;
-- Q3
SELECT round(100*avg(night::INT),2) night_share FROM delivered_orders WHERE live;
-- Q4, Q5, Q9 (on-time: missing delivered_minutes excluded)
SELECT night, count(*) orders, round(avg(gmv),2) aov, round(100*avg((delivered_minutes<=promised_minutes)::INT),2) ontime, round(100*sum(refund)/sum(gmv),2) refund_rate FROM delivered_orders WHERE live GROUP BY 1 ORDER BY 1;
-- Q8
SELECT round(100*avg((n>=2)::INT),2) repeat_pct FROM (SELECT customer_id, count(*) n FROM delivered_orders WHERE live AND night GROUP BY 1);
-- Q10
SELECT count(*)-count(DISTINCT order_id) duplicates_removed FROM orders;
-- Q11
SELECT count(*) utc_rows FROM orders WHERE created_at LIKE '%Z';
-- Q12
SELECT experiment_group, count(DISTINCT e.customer_id) users, count(delivered_orders.order_id) night_orders, round(count(delivered_orders.order_id)/count(DISTINCT e.customer_id),4) per_user
FROM experiment_assignment e LEFT JOIN delivered_orders ON delivered_orders.customer_id=e.customer_id AND delivered_orders.live AND delivered_orders.night GROUP BY 1 ORDER BY 1;
-- Q13 Raw rows
SELECT count(*) FROM orders;
-- Q14 Test rows
SELECT count(*) FROM orders WHERE is_test='True';
-- Q15 Status split (orders)
SELECT status,count(*) FROM orders GROUP BY 1;
-- Q16 Raw city spellings
SELECT city,count(*) FROM orders GROUP BY 1 ORDER BY 2 DESC;
-- Q17 Source split
SELECT source_system,count(*) FROM orders GROUP BY 1;
-- Q18 Missing delivery minutes
SELECT count(*) FROM delivered_orders WHERE delivered_minutes IS NULL;
-- Q19 GMV all weeks
SELECT round(sum(gmv),2) FROM delivered_orders;
-- Q20 Orders by city
SELECT city,count(*) FROM delivered_orders WHERE live GROUP BY 1 ORDER BY 2 DESC;
-- Q21 Night orders by city
SELECT city,count(*) FROM delivered_orders WHERE live AND night GROUP BY 1 ORDER BY 2 DESC;
-- Q22 Night share by city
SELECT city,round(100*avg(night::INT),2) FROM delivered_orders WHERE live GROUP BY 1;
-- Q23 AOV by city and daypart
SELECT city,night,round(avg(gmv),2) FROM delivered_orders WHERE live GROUP BY 1,2 ORDER BY 1,2;
-- Q24 On-time by city
SELECT city,night,round(100*avg((delivered_minutes<=promised_minutes)::INT),2) FROM delivered_orders WHERE live GROUP BY 1,2 ORDER BY 1,2;
-- Q25 Refund rate by city
SELECT city,night,round(100*sum(refund)/sum(gmv),2) FROM delivered_orders WHERE live GROUP BY 1,2 ORDER BY 1,2;
-- Q26 Orders by hour
SELECT hour(created_at) h,count(*) FROM delivered_orders WHERE live GROUP BY 1 ORDER BY 1;
-- Q27 Weekly orders
SELECT date_trunc('week',created_at) w,count(*),sum(night::INT) FROM delivered_orders GROUP BY 1 ORDER BY 1;
-- Q28 Week-on-week growth %
SELECT w,round(100.0*n/lag(n) OVER(ORDER BY w)-100,2) FROM (SELECT date_trunc('week',created_at) w,count(*) n FROM delivered_orders GROUP BY 1) ORDER BY w;
-- Q29 Orders per day before vs after launch
SELECT live,round(count(*)/count(DISTINCT created_at::DATE),1) FROM delivered_orders GROUP BY 1;
-- Q30 Discount % of GMV
SELECT night,round(100*sum(discount)/sum(gmv),2) FROM delivered_orders WHERE live GROUP BY 1;
-- Q31 Average delivery delivery_fee
SELECT night,round(avg(delivery_fee),2) FROM delivered_orders WHERE live GROUP BY 1;
-- Q32 Average delivery minutes
SELECT night,round(avg(delivered_minutes),2) FROM delivered_orders WHERE live GROUP BY 1;
-- Q33 Active customers
SELECT night,count(DISTINCT customer_id) FROM delivered_orders WHERE live GROUP BY 1;
-- Q34 Top 10 customers by GMV
SELECT customer_id,round(sum(gmv),2) g FROM delivered_orders WHERE live GROUP BY 1 ORDER BY g DESC LIMIT 10;
-- Q35 Top store per city
SELECT city,store_id,count(*) n FROM delivered_orders WHERE live GROUP BY 1,2 QUALIFY row_number() OVER(PARTITION BY city ORDER BY count(*) DESC)=1;
-- Q36 Night-enabled stores by city
SELECT city,count(*) FROM stores WHERE night_enabled GROUP BY 1;
-- Q37 Rider cost per order
SELECT night,round(avg(k.rider_cost_per_order),2) FROM delivered_orders JOIN cost_rider_by_hour k ON k.hour=hour(delivered_orders.created_at) WHERE live GROUP BY 1;
-- Q38 Customers by city
SELECT city,count(*) FROM customers GROUP BY 1 ORDER BY 2 DESC;
-- Q39 Signups by month
SELECT date_trunc('month',signup_date) m,count(*) FROM customers GROUP BY 1 ORDER BY 1;
-- Q40 Night orders by signup month
SELECT date_trunc('month',c.signup_date) m,count(*) FROM delivered_orders d JOIN customers c ON c.customer_id=d.customer_id WHERE d.live AND d.night GROUP BY 1 ORDER BY 1;
-- Q41 Riders by city
SELECT city,count(*) FROM riders GROUP BY 1 ORDER BY 2 DESC;
-- Q42 Night orders per active rider by city
SELECT r.city,round(count(DISTINCT d.order_id)/count(DISTINCT r.rider_id),2) FROM delivered_orders d JOIN orders x ON x.order_id=d.order_id JOIN riders r ON r.rider_id=x.rider_id WHERE d.live AND d.night GROUP BY 1 ORDER BY 1;
