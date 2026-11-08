WITH totals AS (
 SELECT supplier_id, supplier_name, supplier_country, count(*) AS sales,
 sum(sale_total_price) AS revenue, avg(CAST(product_price AS DECIMAL(18,6))) AS avg_product_price
 FROM sales_enriched GROUP BY supplier_id, supplier_name, supplier_country
)
SELECT *, sum(revenue) OVER (PARTITION BY supplier_country) AS country_revenue,
 row_number() OVER (ORDER BY revenue DESC, supplier_id) AS revenue_rank FROM totals
