WITH totals AS (
 SELECT store_id, store_name, store_city, store_country, count(*) AS sales,
 sum(sale_total_price) AS revenue, avg(CAST(sale_total_price AS DECIMAL(18,6))) AS avg_check
 FROM sales_enriched GROUP BY store_id, store_name, store_city, store_country
)
SELECT *, sum(revenue) OVER (PARTITION BY store_country, store_city) AS city_revenue,
 sum(revenue) OVER (PARTITION BY store_country) AS country_revenue,
 row_number() OVER (ORDER BY revenue DESC, store_id) AS revenue_rank FROM totals
