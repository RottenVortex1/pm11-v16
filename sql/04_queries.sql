-- Выполнить один раз после успешной загрузки.
SET NAMES utf8mb4 COLLATE utf8mb4_bin;
CREATE VIEW catalog AS
SELECT i.item_id, c.name AS category, b.name AS subcategory,
       p.name, m.name AS manufacturer, z.label AS size, i.available, p.price
FROM stock_item i JOIN size z USING(size_id) JOIN product p USING(product_id)
JOIN manufacturer m USING(manufacturer_id) JOIN subcategory b USING(subcategory_id)
JOIN category c USING(category_id);

CREATE VIEW order_totals AS
SELECT o.order_id,o.ordered_at,u.login,COUNT(*) AS line_count,
       SUM(l.quantity*l.unit_price) AS history_total
FROM sales_order o JOIN customer u USING(customer_id) JOIN order_line l USING(order_id)
GROUP BY o.order_id,o.ordered_at,u.login;

SELECT name,manufacturer,size,available,price FROM catalog ORDER BY item_id;
SELECT * FROM order_totals ORDER BY order_id;
SELECT (SELECT COUNT(*) FROM product) AS models,
 (SELECT COUNT(*) FROM size) AS sizes,
 (SELECT COUNT(*) FROM stock_item) AS positions,
 (SELECT COUNT(*) FROM customer) AS customers,
 (SELECT COUNT(*) FROM sales_order) AS orders,
 (SELECT COUNT(*) FROM order_line) AS order_lines,
 (SELECT SUM(available) FROM stock_item) AS stock_total,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total,
 (SELECT COUNT(*) FROM import_issue WHERE disposition='отклонено') AS rejected_now;

-- Каждая исходная позиция должна найтись в каталоге с тем же остатком.
SELECT s.source_file,s.source_row,s.name,s.size
FROM stg_stock s LEFT JOIN catalog c
 ON c.name=s.name AND c.manufacturer=s.manufacturer AND c.size=s.size
WHERE c.item_id IS NULL OR c.available<>CAST(s.available AS SIGNED);
-- Сверка реквизитов каждой строки истории и её покупателя.
SELECT s.source_file,s.source_row,s.order_id
FROM stg_orders s LEFT JOIN catalog c
 ON c.name=s.name AND c.manufacturer=s.manufacturer AND c.size=s.size AND c.category=s.category
LEFT JOIN order_line l ON l.item_id=c.item_id AND l.order_id=s.order_id
LEFT JOIN sales_order o ON o.order_id=l.order_id
LEFT JOIN customer u ON u.customer_id=o.customer_id
WHERE l.item_id IS NULL OR l.quantity<>s.quantity OR l.unit_price<>CAST(s.unit_price AS DECIMAL(12,2))
 OR o.ordered_at<>s.ordered_at OR CONCAT_WS(' ',u.last_name,u.first_name,NULLIF(u.patronymic,''))<>s.full_name;
