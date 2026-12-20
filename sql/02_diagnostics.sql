SELECT 'products.csv' AS source, COUNT(*) AS rows_loaded, MIN(source_row) AS first_row, MAX(source_row) AS last_row FROM stg_products
UNION ALL SELECT 'sizes.csv',COUNT(*),MIN(source_row),MAX(source_row) FROM stg_sizes
UNION ALL SELECT 'stock.csv',COUNT(*),MIN(source_row),MAX(source_row) FROM stg_stock
UNION ALL SELECT 'users.csv',COUNT(*),MIN(source_row),MAX(source_row) FROM stg_users
UNION ALL SELECT 'orders.csv',COUNT(*),MIN(source_row),MAX(source_row) FROM stg_orders;
SELECT SUM(CAST(available AS SIGNED)) AS source_stock_total FROM stg_stock;
SELECT COUNT(DISTINCT order_id) AS orders, SUM(CAST(quantity AS SIGNED)*CAST(unit_price AS DECIMAL(12,2))) AS source_history_total FROM stg_orders;
SELECT source_file,source_row,name,price FROM stg_products ORDER BY source_row LIMIT 3;
SELECT s.source_file,s.source_row,s.name,s.manufacturer
FROM stg_stock s LEFT JOIN stg_products p ON p.name=s.name AND p.manufacturer=s.manufacturer
WHERE p.name IS NULL ORDER BY s.source_row;
