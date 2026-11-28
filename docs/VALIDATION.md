# Проверка ЛР2 — 2026-11-08

Docker Desktop, Linux aarch64; Spark 3.5.5, PostgreSQL 16, ClickHouse 24.8.

- Полная загрузка 10 CSV: 10 000 строк.
- Звезда: 10 000 продаж, 54 623 единицы, выручка 2 529 852.12; обратное соединение без потерь.
- Все внешние ключи PostgreSQL действуют.
- Spark ETL успешно запущен повторно поверх заполненных таблиц, без дубликатов.
- `make check`: код 0, каждое поле каждой строки сравнено с отдельным SQL-расчётом PostgreSQL.
- Витрины: customers 10 000, products 9, quality 9, stores 10 000, suppliers 10 000, time 12.
- `git diff --check` без замечаний.

Воспроизведение: `make run`, затем `make check`.
