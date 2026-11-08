WITH totals AS (
 SELECT product_name, product_category, count(*) AS sales,
 sum(sale_quantity) AS units, sum(sale_total_price) AS revenue,
 avg(CAST(product_rating AS DECIMAL(18,6))) AS avg_rating, sum(product_reviews) AS reviews
 FROM sales_enriched GROUP BY product_name, product_category
)
SELECT *, sum(revenue) OVER (PARTITION BY product_category) AS category_revenue,
 row_number() OVER (ORDER BY units DESC, product_name, product_category) AS sales_rank
FROM totals
