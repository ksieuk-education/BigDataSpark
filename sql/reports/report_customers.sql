WITH totals AS (
 SELECT customer_id, customer_email, customer_country, count(*) AS sales,
 sum(sale_total_price) AS revenue, avg(CAST(sale_total_price AS DECIMAL(18,6))) AS avg_check
 FROM sales_enriched GROUP BY customer_id, customer_email, customer_country
)
SELECT *, count(*) OVER (PARTITION BY customer_country) AS customers_in_country,
 row_number() OVER (ORDER BY revenue DESC, customer_id) AS revenue_rank
FROM totals
