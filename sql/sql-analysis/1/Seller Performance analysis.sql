USE olist;
SELECT
  seller_id,
  COUNT(DISTINCT order_id) AS order_count,
  ROUND(SUM(price), 2) AS total_sales,
  ROUND(SUM(freight_value), 2) AS total_freight
FROM fct_order_item
GROUP BY seller_id
ORDER BY total_sales DESC
LIMIT 10;

SELECT
  i.seller_id,
  ROUND(AVG(r.review_score), 2) AS avg_review_score,
  COUNT(DISTINCT r.review_id) AS review_count
FROM fct_order_item i
JOIN fct_review r ON i.order_id = r.order_id
GROUP BY i.seller_id
HAVING review_count >= 5
ORDER BY avg_review_score DESC
LIMIT 10;


SELECT
  i.seller_id,
  ROUND(AVG(DATEDIFF(i.shipping_limit_date, o.purchase_ts)), 2) AS avg_processing_days,
  COUNT(DISTINCT o.order_id) AS order_count
FROM fct_order_item i
JOIN fct_order o ON i.order_id = o.order_id
GROUP BY i.seller_id
HAVING order_count >= 5
ORDER BY avg_processing_days ASC
LIMIT 10;


SELECT
  s.seller_state,
  COUNT(DISTINCT s.seller_id) AS seller_count,
  ROUND(SUM(i.price), 2) AS total_sales
FROM fct_order_item i
JOIN dim_seller s ON i.seller_id = s.seller_id
GROUP BY s.seller_state
ORDER BY seller_count DESC;


