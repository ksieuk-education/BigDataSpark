-- =====================================================================================
-- 01. Исходные данные: таблица mock_data и импорт 10 CSV-файлов (по 1000 строк).
--
-- Таблица повторяет структуру CSV один-в-один (это «сырой» слой источника).
-- Типы проставлены сразу: если в файле окажется мусор, загрузка упадёт громко,
-- а не тихо положит строку в text.
-- =====================================================================================

-- Даты в CSV в формате M/D/YYYY (5/14/2021) → для COPY явно задаём порядок месяц/день/год.
SET datestyle TO 'ISO, MDY';

DROP TABLE IF EXISTS public.mock_data;

CREATE TABLE public.mock_data (
    id                   integer,          -- НЕ уникален: в каждом файле 1..1000
    customer_first_name  text,
    customer_last_name   text,
    customer_age         smallint,
    customer_email       text,
    customer_country     text,
    customer_postal_code text,
    customer_pet_type    text,
    customer_pet_name    text,
    customer_pet_breed   text,
    seller_first_name    text,
    seller_last_name     text,
    seller_email         text,
    seller_country       text,
    seller_postal_code   text,
    product_name         text,
    product_category     text,
    product_price        numeric(10, 2),
    product_quantity     integer,
    sale_date            date,
    sale_customer_id     integer,          -- локальный id внутри файла, = id
    sale_seller_id       integer,          -- локальный id внутри файла, = id
    sale_product_id      integer,          -- локальный id внутри файла, = id
    sale_quantity        integer,
    sale_total_price     numeric(12, 2),
    store_name           text,
    store_location       text,
    store_city           text,
    store_state          text,
    store_country        text,
    store_phone          text,
    store_email          text,
    pet_category         text,
    product_weight       numeric(8, 2),
    product_color        text,
    product_size         text,
    product_brand        text,
    product_material     text,
    product_description  text,
    product_rating       numeric(2, 1),
    product_reviews      integer,
    product_release_date date,
    product_expiry_date  date,
    supplier_name        text,
    supplier_contact     text,
    supplier_email       text,
    supplier_phone       text,
    supplier_address     text,
    supplier_city        text,
    supplier_country     text
);

-- Файлы смонтированы в контейнер в /data/mock (см. docker-compose.yaml).
-- Серверный COPY читает файл с диска сервера БД, поэтому нужен суперпользователь
-- (или роль pg_read_server_files) — init-скрипты выполняются от POSTGRES_USER, он суперюзер.
COPY public.mock_data FROM '/data/mock/MOCK_DATA.csv'     WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (1).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (2).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (3).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (4).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (5).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (6).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (7).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (8).csv' WITH (FORMAT csv, HEADER true);
COPY public.mock_data FROM '/data/mock/MOCK_DATA (9).csv' WITH (FORMAT csv, HEADER true);

-- Защита от неполной загрузки: ровно 10 000 строк, иначе init падает.
DO $$
DECLARE
    n bigint;
BEGIN
    SELECT count(*) INTO n FROM public.mock_data;
    IF n <> 10000 THEN
        RAISE EXCEPTION 'mock_data: ожидалось 10000 строк, загружено %', n;
    END IF;
END $$;

ANALYZE public.mock_data;

ALTER TABLE public.mock_data ADD COLUMN source_id bigint GENERATED ALWAYS AS IDENTITY;
ALTER TABLE public.mock_data ADD PRIMARY KEY (source_id);
