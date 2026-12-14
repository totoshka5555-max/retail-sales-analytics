-- Синтетические данные за январь–июнь 2025 года.
-- Повторный запуск оставляет уже загруженные записи с теми же ключами.
BEGIN;
SET LOCAL search_path TO public;

INSERT INTO customers (customer_id, customer_name, email)
SELECT id, 'Покупатель ' || id, 'buyer' || id || '@example.test'
FROM generate_series(1, 100) AS g(id)
ON CONFLICT (customer_id) DO NOTHING;

INSERT INTO categories (category_id, category_name) VALUES
    (1, 'Умный свет'), (2, 'Хранение'), (3, 'Кухня'),
    (4, 'Посуда'), (5, 'Текстиль'), (6, 'Уборка'),
    (7, 'Ванная'), (8, 'Декор'), (9, 'Для растений'), (10, 'Ароматы')
ON CONFLICT (category_id) DO NOTHING;

INSERT INTO products (product_id, category_id, product_name, list_price) VALUES
    (1, 1, 'Настольная лампа', 3490),
    (2, 1, 'Светодиодная лента', 2290),
    (3, 1, 'Умная лампочка', 1490),
    (4, 2, 'Полка настенная', 1990),
    (5, 2, 'Короб для хранения', 890),
    (6, 2, 'Корзина складная', 1290),
    (7, 3, 'Набор ножей', 2490),
    (8, 3, 'Разделочная доска', 790),
    (9, 3, 'Кухонные весы', 1190),
    (10, 4, 'Набор тарелок', 1790),
    (11, 4, 'Кружка', 490),
    (12, 4, 'Стакан', 390),
    (13, 5, 'Плед', 1590),
    (14, 5, 'Наволочка', 690),
    (15, 5, 'Полотенце', 590),
    (16, 6, 'Щётка для уборки', 390),
    (17, 6, 'Губки, набор', 290),
    (18, 6, 'Швабра', 990),
    (19, 7, 'Дозатор для мыла', 690),
    (20, 7, 'Крючки, набор', 390),
    (21, 7, 'Коврик для ванной', 790),
    (22, 8, 'Фоторамка', 490),
    (23, 8, 'Ваза', 990),
    (24, 8, 'Подсвечник', 590),
    (25, 9, 'Цветочный горшок', 590),
    (26, 9, 'Лейка', 490),
    (27, 9, 'Кашпо', 890),
    (28, 10, 'Свеча', 690),
    (29, 10, 'Диффузор', 1190),
    (30, 10, 'Аромасаше', 290)
ON CONFLICT (product_id) DO NOTHING;

-- От 72 заказов в январе до 146 в июне. id 91–100 без покупок.
WITH month_plan (month_start, first_id, last_id) AS (
    VALUES
        (DATE '2025-01-01', 1, 72),
        (DATE '2025-02-01', 73, 150),
        (DATE '2025-03-01', 151, 238),
        (DATE '2025-04-01', 239, 338),
        (DATE '2025-05-01', 339, 454),
        (DATE '2025-06-01', 455, 600)
)
INSERT INTO orders (order_id, customer_id, ordered_at)
SELECT
    g.id,
    CASE WHEN g.id <= 90 THEN g.id ELSE 1 + (g.id * 31 + g.id / 7) % 70 END,
    m.month_start + ((g.id * 17 + g.id / 9) %
        ((m.month_start + INTERVAL '1 month')::date - m.month_start))
FROM month_plan AS m
CROSS JOIN LATERAL generate_series(m.first_id, m.last_id) AS g(id)
ON CONFLICT (order_id) DO NOTHING;

-- Базовый товар есть в каждом заказе. В выходные всегда есть доп. позиция.
-- Три диапазона product_id не пересекаются, поэтому ключ позиции уникален.
WITH basket (order_id, product_id, quantity) AS (
    SELECT order_id, 1 + (order_id * 7 + order_id / 11) % 10, 1 + (order_id % 3 = 0)::int
    FROM orders WHERE order_id BETWEEN 1 AND 600
    UNION ALL
    SELECT order_id, 11 + (order_id * 3 + order_id / 7) % 10, 1 + (order_id % 5 = 0)::int
    FROM orders WHERE order_id BETWEEN 1 AND 600 AND order_id % 4 <> 0
    UNION ALL
    SELECT order_id, 21 + (order_id * 9 + order_id / 13) % 10, 1
    FROM orders
    WHERE order_id BETWEEN 1 AND 600
      AND (EXTRACT(ISODOW FROM ordered_at) >= 6 OR order_id % 11 = 0)
)
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT
    b.order_id,
    b.product_id,
    b.quantity,
    p.list_price * CASE WHEN b.order_id % 7 = 0 THEN 0.90 ELSE 1.00 END
FROM basket AS b
JOIN products AS p ON p.product_id = b.product_id
ON CONFLICT (order_id, product_id) DO NOTHING;

COMMIT;
