-- Запускать в базе shop_analytics. Скрипт создаёт схему один раз.
BEGIN;
SET LOCAL search_path TO public;

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    customer_name VARCHAR(80) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE
);

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY,
    category_name VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    category_id INTEGER NOT NULL REFERENCES categories (category_id),
    product_name VARCHAR(100) NOT NULL UNIQUE,
    list_price NUMERIC(10, 2) NOT NULL CHECK (list_price > 0)
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers (customer_id),
    ordered_at DATE NOT NULL
);

CREATE TABLE order_items (
    order_id INTEGER REFERENCES orders (order_id),
    product_id INTEGER REFERENCES products (product_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    PRIMARY KEY (order_id, product_id)
);

-- Одна строка на заказ. Цена продажи хранится в позиции заказа.
CREATE VIEW v_order_totals AS
SELECT
    o.order_id,
    o.customer_id,
    o.ordered_at,
    COUNT(*) AS line_count,
    SUM(i.quantity) AS total_units,
    SUM(i.quantity * i.unit_price) AS order_total
FROM orders AS o
JOIN order_items AS i ON i.order_id = o.order_id
GROUP BY o.order_id, o.customer_id, o.ordered_at;

COMMIT;
