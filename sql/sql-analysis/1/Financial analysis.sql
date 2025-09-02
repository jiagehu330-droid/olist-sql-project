USE olist;
SELECT
    ROUND(SUM(price), 2) AS gmv_total
FROM fct_order_item;
SELECT
    ROUND(SUM(price) / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM fct_order_item;
SELECT
    ROUND(SUM(price - freight_value), 2) AS gross_profit_estimate,
    ROUND(SUM(price), 2) AS gmv,
    ROUND(SUM(freight_value), 2) AS total_freight
FROM fct_order_item;


SELECT
    payment_type,
    COUNT(*) AS payment_count,
    ROUND(SUM(payment_value), 2) AS total_payment,
    ROUND(AVG(payment_value), 2) AS avg_payment
FROM fct_payment
GROUP BY payment_type
ORDER BY total_payment DESC;


SELECT
    payment_installments,
    COUNT(*) AS transaction_count,
    ROUND(AVG(payment_value), 2) AS avg_payment
FROM fct_payment
GROUP BY payment_installments
ORDER BY payment_installments;


SELECT
    p.category_name_english,
    ROUND(SUM(i.price), 2) AS category_gmv,
    COUNT(*) AS item_count
FROM fct_order_item i
JOIN dim_product p ON i.product_id = p.product_id
GROUP BY p.category_name_english
ORDER BY category_gmv DESC
LIMIT 10;


SELECT
    p.category_name_english,
    ROUND(AVG(i.price), 2) AS avg_price,
    ROUND(AVG(i.freight_value), 2) AS avg_freight
FROM fct_order_item i
JOIN dim_product p ON i.product_id = p.product_id
GROUP BY p.category_name_english
ORDER BY avg_price DESC
LIMIT 10;


SELECT
    i.product_id,
    p.category_name_english,
    COUNT(*) AS sold_count,
    ROUND(SUM(i.price), 2) AS total_sales
FROM fct_order_item i
JOIN dim_product p ON i.product_id = p.product_id
GROUP BY i.product_id, p.category_name_english
ORDER BY sold_count DESC
LIMIT 10;


