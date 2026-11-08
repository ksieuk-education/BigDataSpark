FROM apache/spark:3.5.5-python3
USER root
RUN pip install --no-cache-dir 'psycopg[binary]==3.2.6' 'clickhouse-connect==0.8.17'
ADD https://jdbc.postgresql.org/download/postgresql-42.7.5.jar /opt/spark/jars/postgresql.jar
RUN chmod 644 /opt/spark/jars/postgresql.jar
WORKDIR /app
COPY jobs /app/jobs
COPY scripts /app/scripts
COPY sql /app/sql
ENV PYTHONPATH=/app
USER spark
