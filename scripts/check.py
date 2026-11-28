"""Independent database checks; any discrepancy produces a nonzero exit code."""
import os
from decimal import Decimal
from pathlib import Path

import clickhouse_connect
import psycopg

with psycopg.connect(os.environ['PG_DSN']) as pg:
    expected = pg.execute('SELECT count(*),sum(sale_quantity),sum(sale_total_price) FROM mock_data').fetchone()
    actual = pg.execute('SELECT count(*),sum(sale_quantity),sum(sale_total_price) FROM dwh.fact_sales').fetchone()
    assert expected == actual == (10000, 54623, Decimal('2529852.12')), (expected, actual)
    missing = pg.execute('''SELECT count(*) FROM (
        SELECT source_id, sale_date, btrim(customer_email), btrim(store_email),
          btrim(product_name), btrim(product_category), sale_quantity, sale_total_price FROM mock_data
        EXCEPT ALL
        SELECT sale_id, sale_date, customer_email, store_email, product_name, product_category,
          sale_quantity, sale_total_price FROM dwh.sales_enriched
    ) d''').fetchone()[0]
    assert missing == 0, missing
    ch = clickhouse_connect.get_client(host=os.environ['CH_HOST'], username='lab', password='lab')
    for query in sorted(Path('/app/sql/reports').glob('*.sql')):
        # PostgreSQL executes the same relational report independently of Spark.
        sql = query.read_text().replace('FROM sales_enriched', 'FROM dwh.sales_enriched').replace('AS DOUBLE)', 'AS DOUBLE PRECISION)')
        cursor = pg.execute(sql)
        columns = [c.name for c in cursor.description]
        # Stable keys also detect duplicated or missing rows in the destination.
        keys = {'report_products': ['product_name','product_category'],
                'report_quality': ['product_name','product_category'],
                'report_customers': ['customer_id'], 'report_stores': ['store_id'],
                'report_suppliers': ['supplier_id'], 'report_time': ['year','month']}[query.stem]
        positions = [columns.index(k) for k in keys]
        expected_rows = {tuple(row[i] for i in positions): row for row in cursor.fetchall()}
        result = ch.query(f'SELECT {",".join(columns)} FROM analytics.{query.stem}').result_rows
        assert len(result) == len(expected_rows), (query.stem, len(result), len(expected_rows))
        seen = set()
        for row in result:
            key = tuple(row[i] for i in positions)
            assert key not in seen, (query.stem, 'duplicate', key)
            seen.add(key)
            reference = expected_rows[key]
            for col, value, target in zip(columns, row, reference):
                if isinstance(target, (int, float, Decimal)):
                    assert value is not None and abs(Decimal(str(value)) - Decimal(str(target))) < Decimal('0.000001'), (query.stem, key, col, value, target)
                else:
                    assert value == target, (query.stem, key, col, value, target)
        print(f'{query.stem}: {len(result)} rows, every field matches PostgreSQL')
    ch.close()
print('OK: source, star, joins, all six reports and all calculated fields')
