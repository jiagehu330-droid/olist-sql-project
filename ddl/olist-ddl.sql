CREATE DATABASE IF NOT EXISTS olist DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE olist;
USE olist;

CREATE USER IF NOT EXISTS 'olist'@'%' IDENTIFIED BY 'olistpw';
GRANT ALL PRIVILEGES ON olist.* TO 'olist'@'%';
FLUSH PRIVILEGES;

SET GLOBAL sql_mode='ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';


-- 订单头
CREATE TABLE IF NOT EXISTS stg_orders (
  order_id                  CHAR(32) PRIMARY KEY,
  customer_id               CHAR(32),
  order_status              VARCHAR(32),
  order_purchase_timestamp  DATETIME,
  order_approved_at         DATETIME NULL,
  order_delivered_carrier_date DATETIME NULL,
  order_delivered_customer_date DATETIME NULL,
  order_estimated_delivery_date DATETIME
) ENGINE=InnoDB;

-- 订单明细
CREATE TABLE IF NOT EXISTS stg_order_items (
  order_id           CHAR(32),
  order_item_id      INT,
  product_id         CHAR(32),
  seller_id          CHAR(32),
  shipping_limit_date DATETIME,
  price              DECIMAL(10,2),
  freight_value      DECIMAL(10,2),
  PRIMARY KEY(order_id, order_item_id)
);

-- 支付
CREATE TABLE IF NOT EXISTS stg_order_payments (
  order_id            CHAR(32),
  payment_sequential  INT,
  payment_type        VARCHAR(32),
  payment_installments INT,
  payment_value       DECIMAL(12,2),
  PRIMARY KEY(order_id, payment_sequential)
);

-- 评价
CREATE TABLE IF NOT EXISTS stg_order_reviews (
  review_id               CHAR(32) PRIMARY KEY,
  order_id                CHAR(32),
  review_score            TINYINT,
  review_comment_title    TEXT NULL,
  review_comment_message  TEXT NULL,
  review_creation_date    DATETIME,
  review_answer_timestamp DATETIME NULL
);

-- 顾客
CREATE TABLE IF NOT EXISTS stg_customers (
  customer_id              CHAR(32) PRIMARY KEY,
  customer_unique_id       CHAR(32),
  customer_zip_code_prefix INT,
  customer_city            VARCHAR(128),
  customer_state           VARCHAR(8)
);

-- 卖家
CREATE TABLE IF NOT EXISTS stg_sellers (
  seller_id                CHAR(32) PRIMARY KEY,
  seller_zip_code_prefix   INT,
  seller_city              VARCHAR(128),
  seller_state             VARCHAR(8)
);

-- 商品
CREATE TABLE IF NOT EXISTS stg_products (
  product_id                    CHAR(32) PRIMARY KEY,
  product_category_name         VARCHAR(128) NULL,
  product_name_length           INT NULL,
  product_description_length    INT NULL,
  product_photos_qty            INT NULL,
  product_weight_g              INT NULL,
  product_length_cm             INT NULL,
  product_height_cm             INT NULL,
  product_width_cm              INT NULL
);

-- 地理
CREATE TABLE IF NOT EXISTS stg_geolocation (
  geolocation_zip_code_prefix INT,
  geolocation_lat DECIMAL(9,6),
  geolocation_lng DECIMAL(9,6),
  geolocation_city  VARCHAR(128),
  geolocation_state VARCHAR(8)
);

-- 类别翻译
CREATE TABLE IF NOT EXISTS stg_category_translation (
  product_category_name         VARCHAR(128) PRIMARY KEY,   -- 葡语
  product_category_name_english VARCHAR(128)
);
-- 维度：客户（以 customer_unique_id 作为业务唯一，生成 surrogate key）
CREATE TABLE IF NOT EXISTS dim_customer (
  customer_key        INT AUTO_INCREMENT PRIMARY KEY,
  customer_unique_id  CHAR(32) UNIQUE,
  first_customer_id   CHAR(32),         -- 首次出现的那个 customer_id（便于回溯）
  city                VARCHAR(128),
  state               VARCHAR(8),
  zip_code_prefix     INT
) ENGINE=InnoDB;

-- 维度：卖家
CREATE TABLE IF NOT EXISTS dim_seller (
  seller_key   INT AUTO_INCREMENT PRIMARY KEY,
  seller_id    CHAR(32) UNIQUE,
  city         VARCHAR(128),
  state        VARCHAR(8),
  zip_code_prefix INT
);

-- 维度：商品（带英文类别名）
CREATE TABLE IF NOT EXISTS dim_product (
  product_key  INT AUTO_INCREMENT PRIMARY KEY,
  product_id   CHAR(32) UNIQUE,
  category_pt  VARCHAR(128),
  category_en  VARCHAR(128),
  weight_g     INT,
  length_cm    INT,
  height_cm    INT,
  width_cm     INT,
  name_len     INT,
  desc_len     INT,
  photos_qty   INT
);

-- 维度：日期（常用的日历维）
CREATE TABLE IF NOT EXISTS dim_date (
  date_key DATE PRIMARY KEY,
  y INT, m INT, d INT, q INT,
  dow INT, is_weekend TINYINT
);

-- 事实：订单（订单级别）
CREATE TABLE IF NOT EXISTS fct_order (
  order_id                  CHAR(32) PRIMARY KEY,
  customer_key              INT,
  order_status              VARCHAR(32),
  purchase_ts               DATETIME,
  approved_at               DATETIME NULL,
  delivered_carrier_date    DATETIME NULL,
  delivered_customer_date   DATETIME NULL,
  estimated_delivery_date   DATETIME,
  FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key)
);

-- 事实：订单明细（商品粒度）
CREATE TABLE IF NOT EXISTS fct_order_item (
  order_id        CHAR(32),
  order_item_id   INT,
  product_key     INT,
  seller_key      INT,
  shipping_limit_date DATETIME,
  price           DECIMAL(10,2),
  freight_value   DECIMAL(10,2),
  PRIMARY KEY(order_id, order_item_id),
  FOREIGN KEY (product_key) REFERENCES dim_product(product_key),
  FOREIGN KEY (seller_key)  REFERENCES dim_seller(seller_key)
);

-- 事实：支付
CREATE TABLE IF NOT EXISTS fct_payment (
  order_id            CHAR(32),
  payment_sequential  INT,
  payment_type        VARCHAR(32),
  payment_installments INT,
  payment_value       DECIMAL(12,2),
  PRIMARY KEY(order_id, payment_sequential),
  FOREIGN KEY (order_id) REFERENCES fct_order(order_id)
);

-- 事实：评价
CREATE TABLE IF NOT EXISTS fct_review (
  review_id               CHAR(32) PRIMARY KEY,
  order_id                CHAR(32),
  review_score            TINYINT,
  review_creation_date    DATETIME,
  review_answer_timestamp DATETIME NULL,
  FOREIGN KEY (order_id) REFERENCES fct_order(order_id)
);

-- 索引（后续分析常用）
CREATE INDEX idx_fct_order_purchase_ts ON fct_order(purchase_ts);
CREATE INDEX idx_fct_order_customer_key ON fct_order(customer_key, purchase_ts);
CREATE INDEX idx_item_product ON fct_order_item(product_key);
CREATE INDEX idx_item_seller  ON fct_order_item(seller_key);

INSERT INTO dim_customer (customer_id, customer_city, customer_state)
SELECT DISTINCT customer_id, customer_city, customer_state
FROM stg_customers;

-- 关闭外键检查（避免报错）
SET FOREIGN_KEY_CHECKS = 0;

-- 先删事实表
DROP TABLE IF EXISTS fct_review;
DROP TABLE IF EXISTS fct_payment;
DROP TABLE IF EXISTS fct_order_item;
DROP TABLE IF EXISTS fct_order;

-- 再删维度表
DROP TABLE IF EXISTS dim_product;
DROP TABLE IF EXISTS dim_seller;
DROP TABLE IF EXISTS dim_customer;
DROP TABLE IF EXISTS dim_date;

-- 开启外键检查
SET FOREIGN_KEY_CHECKS = 1;

DROP TABLE IF EXISTS dim_customer;
CREATE TABLE dim_customer (
    customer_id CHAR(32) PRIMARY KEY,
    customer_unique_id CHAR(32),
    customer_city VARCHAR(100),
    customer_state CHAR(2)
);
INSERT INTO dim_customer (customer_id, customer_unique_id, customer_city, customer_state)
SELECT customer_id, customer_unique_id, customer_city, customer_state
FROM stg_customers;
DROP TABLE IF EXISTS dim_seller;
CREATE TABLE dim_seller (
    seller_id CHAR(32) PRIMARY KEY,
    seller_city VARCHAR(100),
    seller_state CHAR(2)
);

INSERT INTO dim_seller (seller_id, seller_city, seller_state)
SELECT DISTINCT seller_id, seller_city, seller_state
FROM stg_sellers;


DROP TABLE IF EXISTS dim_product;
CREATE TABLE dim_product (
    product_id CHAR(32) PRIMARY KEY,
    category_name VARCHAR(100),
    category_name_english VARCHAR(100),
    product_name_length INT,
    product_description_length INT,
    product_photos_qty INT,
    product_weight_g INT,
    product_length_cm INT,
    product_height_cm INT,
    product_width_cm INT
);

INSERT INTO dim_product
SELECT
    p.product_id,
    p.product_category_name,
    t.product_category_name_english,
    p.product_name_lenght,
    p.product_description_lenght,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
FROM stg_products p
LEFT JOIN stg_category_translation t
    ON p.product_category_name = t.product_category_name;


DROP TABLE IF EXISTS dim_date;
CREATE TABLE dim_date (
    date_id DATE PRIMARY KEY,
    year INT,
    quarter INT,
    month INT,
    week INT,
    day INT,
    weekday INT,
    is_weekend BOOLEAN
);

WITH RECURSIVE seq AS (SELECT DATE('2016-01-01') AS dt
                       UNION ALL
                       SELECT DATE_ADD(dt, INTERVAL 1 DAY)
                       FROM seq
                       WHERE dt < '2018-12-31')
INSERT INTO dim_date
SELECT
    dt,
    YEAR(dt),
    QUARTER(dt),
    MONTH(dt),
    WEEK(dt),
    DAY(dt),
    WEEKDAY(dt),
    CASE WHEN WEEKDAY(dt) IN (5,6) THEN TRUE ELSE FALSE END
FROM seq;


DROP TABLE IF EXISTS fct_order;
CREATE TABLE fct_order (
    order_id CHAR(32) PRIMARY KEY,
    customer_id CHAR(32),
    order_status VARCHAR(32),
    purchase_ts DATETIME,
    approved_ts DATETIME,
    delivered_carrier_ts DATETIME,
    delivered_customer_ts DATETIME,
    estimated_delivery_ts DATETIME,
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id)
);

INSERT INTO fct_order
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date
FROM stg_orders;


DROP TABLE IF EXISTS fct_order_item;
CREATE TABLE fct_order_item (
    order_id CHAR(32),
    order_item_id INT,
    product_id CHAR(32),
    seller_id CHAR(32),
    shipping_limit_date DATETIME,
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2),
    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (order_id) REFERENCES fct_order(order_id),
    FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
    FOREIGN KEY (seller_id) REFERENCES dim_seller(seller_id)
);

INSERT INTO fct_order_item
SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date,
    price,
    freight_value
FROM stg_order_items;




DROP TABLE IF EXISTS fct_payment;
CREATE TABLE fct_payment (
    order_id CHAR(32),
    payment_sequential INT,
    payment_type VARCHAR(32),
    payment_installments INT,
    payment_value DECIMAL(10,2),
    FOREIGN KEY (order_id) REFERENCES fct_order(order_id)
);

INSERT INTO fct_payment
SELECT
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
FROM stg_order_payments;


DROP TABLE IF EXISTS fct_review;
CREATE TABLE fct_review (
    review_id CHAR(32) PRIMARY KEY,
    order_id CHAR(32),
    review_score INT,
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date DATETIME,
    review_answer_ts DATETIME,
    FOREIGN KEY (order_id) REFERENCES fct_order(order_id)
);


TRUNCATE TABLE fct_review;


TRUNCATE TABLE fct_review;

INSERT INTO fct_review (
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_ts   -- 注意目标表这里的列名
)
SELECT
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp  -- 源表里的字段名
FROM (
    SELECT
        review_id,
        order_id,
        review_score,
        review_comment_title,
        review_comment_message,
        review_creation_date,
        review_answer_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY review_id
            ORDER BY review_creation_date DESC
        ) AS rn
    FROM stg_order_reviews
) t
WHERE rn = 1;





TRUNCATE TABLE dim_date;

SET SESSION cte_max_recursion_depth = 2000;

INSERT INTO dim_date (date_id, year, quarter, month, week, day, weekday, is_weekend)
WITH RECURSIVE seq AS (
  SELECT DATE('2016-01-01') AS dt
  UNION ALL
  SELECT DATE_ADD(dt, INTERVAL 1 DAY)
  FROM seq
  WHERE dt < '2018-12-31'
)
SELECT
  dt AS date_id,
  YEAR(dt) AS year,
  QUARTER(dt) AS quarter,
  MONTH(dt) AS month,
  WEEK(dt) AS week,
  DAY(dt) AS day,
  WEEKDAY(dt) AS weekday,
  CASE WHEN WEEKDAY(dt) IN (5,6) THEN TRUE ELSE FALSE END AS is_weekend
FROM seq;

数据验证 & 质量检查

SELECT customer_id, COUNT(*)
FROM dim_customer
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT customer_id
FROM fct_order
WHERE customer_id NOT IN (
  SELECT customer_id FROM dim_customer
);


-- staging 唯一客户数
SELECT COUNT(DISTINCT customer_id) FROM stg_customers;

-- 维度表客户数
SELECT COUNT(*) FROM dim_customer;


SELECT COUNT(*) FROM dim_customer WHERE customer_unique_id IS NULL;
SELECT COUNT(*) FROM fct_order WHERE purchase_ts IS NULL;

-- 日期范围
SELECT MIN(order_purchase_timestamp), MAX(order_purchase_timestamp) FROM fct_order;

-- 金额为负（异常）
SELECT * FROM fct_order WHERE payment_value < 0;

分析 SQL（核心业务指标）

-- 总成交金额（GMV）
-- 统计所有订单明细的商品成交金额总和（不含运费）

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

-- Cohort 留存分析（以首单月份分 cohort，看次月是否复购）
-- 注意：结果格式适合导出后透视表可视化

-- 留存分析：基于首单月构建 Cohort，统计每月的留存人数

WITH first_order AS (
  SELECT
    customer_id,
    MIN(DATE(purchase_ts)) AS first_order_date
  FROM fct_order
  GROUP BY customer_id
),
cohort_orders AS (
  SELECT
    o.customer_id,
    DATE(o.purchase_ts) AS order_date,
    DATE(f.first_order_date) AS cohort_date,
    TIMESTAMPDIFF(MONTH, f.first_order_date, o.purchase_ts) AS month_number
  FROM fct_order o
  JOIN first_order f ON o.customer_id = f.customer_id
)
SELECT
  cohort_date,
  month_number,
  COUNT(DISTINCT customer_id) AS retained_users
FROM cohort_orders
GROUP BY cohort_date, month_number
ORDER BY cohort_date, month_number;


-- 用户下单次数分类：仅首单 vs 复购

WITH user_order_count AS (
  SELECT
    customer_id,
    COUNT(DISTINCT order_id) AS order_count
  FROM fct_order
  GROUP BY customer_id
)
SELECT
  CASE
    WHEN order_count = 1 THEN '仅首单'
    ELSE '复购用户'
  END AS user_type,
  COUNT(*) AS user_count
FROM user_order_count
GROUP BY user_type;

-- 用户下单频率（两次下单间隔天数）

-- 用户下单频率（连续订单之间的平均间隔天数）
-- 使用 LAG 函数 + DATEDIFF 实现

WITH ordered AS (
  SELECT
    customer_key,
    purchase_ts,
    LAG(purchase_ts) OVER (
      PARTITION BY customer_key
      ORDER BY purchase_ts
    ) AS last_order_ts
  FROM fct_order
),
with_diff AS (
  SELECT
    customer_key,
    DATEDIFF(purchase_ts, last_order_ts) AS days_between
  FROM ordered
  WHERE last_order_ts IS NOT NULL
)
SELECT
  ROUND(AVG(days_between), 2) AS avg_days_between_orders,
  COUNT(*) AS user_count
FROM with_diff;


-- 按州 + 城市统计用户数量分布（TOP 100）

SELECT
  customer_state,
  customer_city,
  COUNT(*) AS user_count
FROM dim_customer
GROUP BY customer_state, customer_city
ORDER BY user_count DESC
LIMIT 100;


-- 检查哪些用户有超过一单（应该有才对）
SELECT customer_id, COUNT(*) AS order_count
FROM fct_order
GROUP BY customer_id
HAVING COUNT(*) >= 2
ORDER BY order_count DESC
LIMIT 10;


SELECT customer_id, COUNT(*) AS order_count
FROM stg_orders
GROUP BY customer_id
HAVING COUNT(*) >= 2
ORDER BY order_count DESC
LIMIT 10;

SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS order_count
FROM stg_orders o
JOIN stg_customers c ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id
HAVING order_count >= 2
ORDER BY order_count DESC
LIMIT 10;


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


