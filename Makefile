COMPOSE := docker compose
.DEFAULT_GOAL := help
.PHONY: help up run check down
help:
	@echo 'make up     — PostgreSQL и ClickHouse'
	@echo 'make run    — собрать образ и выполнить Spark ETL'
	@echo 'make check  — независимая сверка источника, звезды и шести витрин'
	@echo 'make down   — остановить стенд, сохранив данные'
up:
	$(COMPOSE) up -d --wait postgres clickhouse
run: up
	$(COMPOSE) build spark
	$(COMPOSE) run --rm spark
check:
	$(COMPOSE) run --rm --entrypoint python3 spark /app/scripts/check.py
down:
	$(COMPOSE) down
