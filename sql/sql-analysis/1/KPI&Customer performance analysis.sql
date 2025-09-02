- 总成交金额（GMV）
-- 统计所有订单明细的商品成交金额总和（不含运费）
USE olist;

SELECT
    ROUND(SUM(price), 2) AS gmv_total
FROM fct_order_item;

-- 客单价（平均每单成交金额）
-- 使用：总成交金额 / 总订单数

SELECT
    ROUND(SUM(price) / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM fct_order_item;

-- 成交订单数 & 用户数统计
-- 用于衡量平台成交活跃度

SELECT
    COUNT(DISTINCT o.order_id) AS order_count,
    COUNT(DISTINCT o.customer_id) AS user_count
FROM fct_order o;

-- 成交转化率（下单 / 访问）
-- 注意：Olist 数据集中没有访问行为，这里模拟：每个用户有 5 次访问

WITH visit_simulation AS (
  SELECT
    customer_id,
    COUNT(DISTINCT order_id) AS order_count,
    COUNT(DISTINCT order_id) * 5 AS visit_count
  FROM fct_order
  GROUP BY customer_id
)
SELECT
  ROUND(SUM(order_count) / SUM(visit_count), 4) AS conversion_rate
FROM visit_simulation;


-- 各订单状态数量分布
-- 可用于计算异常率、流转效率等

SELECT
    order_status,
    COUNT(*) AS order_count
FROM fct_order
GROUP BY order_status
ORDER BY order_count DESC;

-- 以 customer_unique_id 为维度做 Cohort 分析（留存）

WITH first_order AS (
  SELECT
    c.customer_unique_id,
    MIN(DATE(o.purchase_ts)) AS first_order_date
  FROM fct_order o
  JOIN stg_customers c ON o.customer_id = c.customer_id
  GROUP BY c.customer_unique_id
),
cohort_orders AS (
  SELECT
    c.customer_unique_id,
    DATE(o.purchase_ts) AS order_date,
    DATE(f.first_order_date) AS cohort_date,
    TIMESTAMPDIFF(MONTH, f.first_order_date, o.purchase_ts) AS month_number
  FROM fct_order o
  JOIN stg_customers c ON o.customer_id = c.customer_id
  JOIN first_order f ON c.customer_unique_id = f.customer_unique_id
)
SELECT
  cohort_date,
  month_number,
  COUNT(DISTINCT customer_unique_id) AS retained_users
FROM cohort_orders
GROUP BY cohort_date, month_number
ORDER BY cohort_date, month_number;

-- 判断用户是否复购：以 customer_unique_id 为单位统计订单数

WITH user_order_count AS (
  SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS order_count
  FROM fct_order o
  JOIN stg_customers c ON o.customer_id = c.customer_id
  GROUP BY c.customer_unique_id
)
SELECT
  CASE
    WHEN order_count = 1 THEN '仅首单'
    ELSE '复购用户'
  END AS user_type,
  COUNT(*) AS user_count
FROM user_order_count
GROUP BY user_type;


-- 分析同一用户连续订单之间的平均时间间隔

WITH ordered AS (
  SELECT
    c.customer_unique_id,
    o.purchase_ts,
    LAG(o.purchase_ts) OVER (
      PARTITION BY c.customer_unique_id
      ORDER BY o.purchase_ts
    ) AS last_order_ts
  FROM fct_order o
  JOIN stg_customers c ON o.customer_id = c.customer_id
),
with_diff AS (
  SELECT
    customer_unique_id,
    DATEDIFF(purchase_ts, last_order_ts) AS days_between
  FROM ordered
  WHERE last_order_ts IS NOT NULL
)
SELECT
  ROUND(AVG(days_between), 2) AS avg_days_between_orders,
  COUNT(*) AS user_count
FROM with_diff;


