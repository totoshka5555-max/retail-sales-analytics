-- 1. Какие заказы сделаны в июне? WHERE и сортировка ORDER BY.
SELECT order_id, customer_id, ordered_at
FROM public.orders
WHERE ordered_at >= DATE '2025-06-01' AND ordered_at < DATE '2025-07-01'
ORDER BY ordered_at, order_id;

-- 2. Сколько заказов и какая выручка по месяцам? GROUP BY.
SELECT date_trunc('month', ordered_at)::date AS month,
       COUNT(*) AS order_count, SUM(order_total) AS revenue
FROM public.v_order_totals
GROUP BY 1
ORDER BY 1;

-- 3. Кто оформил заказы? JOIN двух таблиц.
SELECT o.order_id, o.ordered_at, c.customer_name
FROM public.orders AS o
JOIN public.customers AS c ON c.customer_id = o.customer_id
ORDER BY o.order_id;

-- 4. Какие 5 товаров принесли больше всего выручки? JOIN трёх таблиц.
SELECT p.product_name, c.category_name, SUM(i.quantity * i.unit_price) AS revenue
FROM public.order_items AS i
JOIN public.products AS p ON p.product_id = i.product_id
JOIN public.categories AS c ON c.category_id = p.category_id
GROUP BY p.product_id, p.product_name, c.category_name
ORDER BY revenue DESC, p.product_id
LIMIT 5;

-- 5. Кто зарегистрирован, но не сделал ни одного заказа? LEFT JOIN.
SELECT c.customer_id, c.customer_name
FROM public.customers AS c
LEFT JOIN public.orders AS o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;

-- 6. У каких покупателей 10 и более заказов? HAVING фильтрует группы.
SELECT customer_id, COUNT(*) AS order_count
FROM public.orders
GROUP BY customer_id
HAVING COUNT(*) >= 10
ORDER BY order_count DESC, customer_id;

-- 7. Какие заказы дороже среднего чека? Подзапрос.
SELECT order_id, ordered_at, order_total
FROM public.v_order_totals
WHERE order_total > (SELECT AVG(order_total) FROM public.v_order_totals)
ORDER BY order_total DESC, order_id;

-- 8. Как меняется накопленная выручка? CTE и оконная функция.
WITH monthly AS (
    SELECT date_trunc('month', ordered_at)::date AS month,
           SUM(order_total) AS revenue
    FROM public.v_order_totals
    GROUP BY 1
)
SELECT month, revenue,
       SUM(revenue) OVER (ORDER BY month ROWS UNBOUNDED PRECEDING) AS running_revenue
FROM monthly
ORDER BY month;
