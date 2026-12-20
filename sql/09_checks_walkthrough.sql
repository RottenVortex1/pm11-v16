-- ПМ.11, вариант 16. Выполнять блоками, только на отдельной копии.
-- Создать пустую pm11_check_v16, выполнить 01_schema.sql, 02_staging.sql
-- и импорт пяти CSV по README. Не запускать 03_import.sql до блока 1.
USE pm11_check_v16;
SET NAMES utf8mb4 COLLATE utf8mb4_bin;

-- 1. Записать прежние значения и внести два дефекта в промежуточный слой.
SELECT source_row,name FROM stg_stock WHERE source_row=2;
SELECT source_row,quantity FROM stg_orders WHERE source_row=2;
UPDATE stg_stock SET name='Несуществующая модель' WHERE source_row=2;
UPDATE stg_orders SET quantity='0' WHERE source_row=2;

-- 2. Теперь выполнить файл 03_import.sql целиком. Ожидается ошибка 1644.
-- Следующим отдельным запросом получить отклонения и сохранить CSV до повтора.
SELECT source_file,source_row,issue_code,reason,disposition,old_value,new_value
FROM import_issue WHERE disposition='отклонено' ORDER BY source_file,source_row,issue_code;
SELECT COUNT(*) AS reasons, COUNT(DISTINCT source_file,source_row) AS rejected_rows
FROM import_issue WHERE disposition='отклонено';
SELECT (SELECT COUNT(*) FROM product) AS models,
 (SELECT COUNT(*) FROM stock_item) AS positions, (SELECT COUNT(*) FROM customer) AS customers,
 (SELECT COUNT(*) FROM sales_order) AS orders, (SELECT COUNT(*) FROM order_line) AS order_lines;

-- 3. Вернуть значения из stock.csv и orders.csv, затем выполнить только CALL.
UPDATE stg_stock SET name='Ласты короткие' WHERE source_row=2;
UPDATE stg_orders SET quantity='1' WHERE source_row=2;
CALL import_checked();
SELECT (SELECT COUNT(*) FROM product) AS models,
 (SELECT COUNT(*) FROM size) AS sizes,
 (SELECT COUNT(*) FROM stock_item) AS positions,
 (SELECT COUNT(*) FROM customer) AS customers,
 (SELECT COUNT(*) FROM sales_order) AS orders,
 (SELECT COUNT(*) FROM order_line) AS order_lines,
 (SELECT SUM(available) FROM stock_item) AS stock_total,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total,
 (SELECT COUNT(*) FROM import_issue WHERE disposition='отклонено') AS rejected_now;

-- 4. Выполнить целиком в одном подключении. Цена должна вернуться к 116.00.
START TRANSACTION;
SET @pid=(SELECT s.product_id FROM stock_item s JOIN order_line l USING(item_id)
          ORDER BY l.order_id,l.item_id LIMIT 1);
SELECT 'before' AS phase,price AS current_price,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total FROM product WHERE product_id=@pid;
UPDATE product SET price=price+17 WHERE product_id=@pid;
SELECT 'after' AS phase,price AS current_price,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total FROM product WHERE product_id=@pid;
ROLLBACK;
SELECT 'restored' AS phase,price AS current_price,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total FROM product WHERE product_id=@pid;

-- 5а. Выполнить отдельно. Ожидается 1062.
INSERT INTO stock_item(product_id,size_id,available)
SELECT product_id,size_id,available FROM stock_item ORDER BY item_id LIMIT 1;

-- 5б. Выполнить отдельно. Ожидается 4025.
UPDATE stock_item SET available=-1 ORDER BY item_id LIMIT 1;

-- 5в. Выполнить отдельно. Ожидается 1452.
INSERT INTO stock_item(product_id,size_id,available)
SELECT MAX(product_id)+1000,(SELECT MIN(size_id) FROM size),0 FROM product;

-- 6. Допустимое изменение с возвратом и повторная сверка.
START TRANSACTION;
SELECT item_id,available FROM stock_item ORDER BY item_id LIMIT 1;
UPDATE stock_item SET available=available+1 ORDER BY item_id LIMIT 1;
SELECT item_id,available FROM stock_item ORDER BY item_id LIMIT 1;
ROLLBACK;
SELECT item_id,available FROM stock_item ORDER BY item_id LIMIT 1;
SELECT (SELECT COUNT(*) FROM product) AS models,
 (SELECT COUNT(*) FROM size) AS sizes,
 (SELECT COUNT(*) FROM stock_item) AS positions,
 (SELECT COUNT(*) FROM customer) AS customers,
 (SELECT COUNT(*) FROM sales_order) AS orders,
 (SELECT COUNT(*) FROM order_line) AS order_lines,
 (SELECT SUM(available) FROM stock_item) AS stock_total,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total,
 (SELECT COUNT(*) FROM import_issue WHERE disposition='отклонено') AS rejected_now;
