USE olist;

SELECT
  ROUND(AVG(DATEDIFF(delivered_customer_ts, purchase_ts)), 2) AS avg_delivery_days
FROM fct_order
WHERE delivered_customer_ts IS NOT NULL;


SELECT
  ROUND(SUM(CASE
              WHEN delivered_customer_ts > estimated_delivery_ts THEN 1
              ELSE 0
            END) / COUNT(*), 4) AS late_delivery_rate
FROM fct_order
WHERE delivered_customer_ts IS NOT NULL
  AND estimated_delivery_ts IS NOT NULL;


SELECT
  c.customer_state,
  ROUND(AVG(DATEDIFF(o.delivered_customer_ts, o.purchase_ts)), 2) AS avg_delivery_days
FROM fct_order o
JOIN dim_customer c ON o.customer_id = c.customer_id
WHERE o.delivered_customer_ts IS NOT NULL
GROUP BY c.customer_state
ORDER BY avg_delivery_days DESC;



SELECT
  ROUND(
    SUM(CASE
          WHEN i.shipping_limit_date < o.approved_ts THEN 1
          ELSE 0
        END) / COUNT(*),
    4
  ) AS seller_late_ship_rate
FROM fct_order_item i
JOIN fct_order o ON i.order_id = o.order_id
WHERE i.shipping_limit_date IS NOT NULL
  AND o.approved_ts IS NOT NULL;


