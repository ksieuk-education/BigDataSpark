"""PostgreSQL -> Spark star -> PostgreSQL -> Spark reports -> ClickHouse."""
import os
from pathlib import Path

import clickhouse_connect
import psycopg
from pyspark.sql import SparkSession, functions as F, types as T

ROOT = Path('/app')
JDBC = os.environ['PG_JDBC']
PROPERTIES = {'user': 'lab', 'password': 'lab', 'driver': 'org.postgresql.Driver'}


def publish(client, name, frame):
    def ch_type(dtype):
        if isinstance(dtype, T.DecimalType):
            return f'Decimal(38,{dtype.scale})'
        if isinstance(dtype, (T.IntegerType, T.LongType, T.ShortType)):
            return 'Int64'
        if isinstance(dtype, (T.FloatType, T.DoubleType)):
            return 'Float64'
        if isinstance(dtype, T.DateType):
            return 'Date'
        if isinstance(dtype, T.StringType):
            return 'String'
        raise TypeError(dtype)

    columns = ', '.join(f'`{f.name}` Nullable({ch_type(f.dataType)})' for f in frame.schema)
    # Build a replacement before publishing, so readers never see a half-written report.
    client.command(f'DROP TABLE IF EXISTS analytics.{name}__next')
    client.command(f'CREATE TABLE analytics.{name}__next ({columns}) ENGINE=MergeTree ORDER BY tuple()')
    batch = []
    for row in frame.toLocalIterator():
        batch.append(list(row))
        if len(batch) == 1000:
            client.insert(f'analytics.{name}__next', batch, column_names=frame.columns)
            batch.clear()
    if batch:
        client.insert(f'analytics.{name}__next', batch, column_names=frame.columns)
    if client.command(f'EXISTS TABLE analytics.{name}'):
        client.command(f'EXCHANGE TABLES analytics.{name} AND analytics.{name}__next')
        client.command(f'DROP TABLE analytics.{name}__next')
    else:
        client.command(f'RENAME TABLE analytics.{name}__next TO analytics.{name}')
    print(f'Published {name}', flush=True)


def main():
    spark = SparkSession.builder.appName('Sales star and reports').getOrCreate()
    spark.sparkContext.setLogLevel('WARN')
    with psycopg.connect(os.environ['PG_DSN']) as conn:
        conn.execute((ROOT / 'sql/star.sql').read_text())
        conn.execute('TRUNCATE dwh.fact_sales, dwh.dim_customer, dwh.dim_seller, '
                     'dwh.dim_product, dwh.dim_store, dwh.dim_supplier, dwh.dim_date')
    source = spark.read.jdbc(JDBC, 'public.mock_data', properties=PROPERTIES)
    for field in source.schema:
        if isinstance(field.dataType, T.StringType):
            source = source.withColumn(field.name, F.trim(F.col(field.name)))
    source = source.cache()
    assert source.count() == 10000, 'Incomplete source load'
    for entity in ['customer', 'seller', 'product', 'store', 'supplier']:
        columns = [c for c in source.columns if c.startswith(entity + '_')]
        if entity == 'product':
            columns += ['pet_category']
        dim = source.select(F.col('source_id').alias(entity + '_id'), *columns)
        dim.coalesce(2).write.jdbc(JDBC, f'dwh.dim_{entity}', 'append', PROPERTIES)
    dates = source.select('sale_date').distinct().select(
        F.date_format('sale_date', 'yyyyMMdd').cast('int').alias('date_key'),
        'sale_date', F.year('sale_date').alias('year'), F.month('sale_date').alias('month'),
        F.quarter('sale_date').alias('quarter'))
    dates.write.jdbc(JDBC, 'dwh.dim_date', 'append', PROPERTIES)
    facts = source.select(
        F.col('source_id').alias('sale_id'),
        *[F.col('source_id').alias(e + '_id') for e in ['customer', 'seller', 'product', 'store', 'supplier']],
        F.date_format('sale_date', 'yyyyMMdd').cast('int').alias('date_key'),
        'sale_quantity', 'sale_total_price')
    facts.coalesce(2).write.jdbc(JDBC, 'dwh.fact_sales', 'append', PROPERTIES)
    source.unpersist()
    # Read the stored star, rather than calculating reports from the raw source.
    enriched = spark.read.jdbc(JDBC, 'dwh.sales_enriched', properties=PROPERTIES).cache()
    assert enriched.count() == 10000, 'Broken dimension joins'
    enriched.createOrReplaceTempView('sales_enriched')
    client = clickhouse_connect.get_client(host=os.environ['CH_HOST'], username='lab', password='lab')
    for query in sorted((ROOT / 'sql/reports').glob('*.sql')):
        publish(client, query.stem, spark.sql(query.read_text()))
    client.close()
    spark.stop()


if __name__ == '__main__':
    main()
