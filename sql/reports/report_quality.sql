WITH totals AS (
 SELECT product_name, product_category, count(*) AS sales,
 sum(sale_quantity) AS units, sum(sale_total_price) AS revenue,
 avg(CAST(product_rating AS DECIMAL(18,6))) AS avg_rating, min(product_rating) AS min_rating,
 max(product_rating) AS max_rating, sum(product_reviews) AS reviews,
 corr(CAST(product_rating AS DOUBLE), CAST(sale_quantity AS DOUBLE)) AS rating_sales_correlation
 FROM sales_enriched GROUP BY product_name, product_category
)
SELECT *, row_number() OVER (ORDER BY avg_rating DESC, product_name, product_category) AS best_rating_rank,
 row_number() OVER (ORDER BY avg_rating ASC, product_name, product_category) AS worst_rating_rank,
 row_number() OVER (ORDER BY reviews DESC, product_name, product_category) AS reviews_rank
FROM totals
