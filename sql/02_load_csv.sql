-- Запуск из корня проекта через клиент mysql с --local-infile=1.
-- Для phpMyAdmin см. README.md. Файл не требуется при импорте через форму.
SET NAMES utf8mb4 COLLATE utf8mb4_bin;

LOAD DATA LOCAL INFILE 'data/variant-16/products.csv' INTO TABLE stg_products
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (category,subcategory,image_path,name,manufacturer,description,composition,price);
SHOW WARNINGS;

LOAD DATA LOCAL INFILE 'data/variant-16/sizes.csv' INTO TABLE stg_sizes
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (label);
SHOW WARNINGS;

LOAD DATA LOCAL INFILE 'data/variant-16/stock.csv' INTO TABLE stg_stock
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (name,manufacturer,size,available);
SHOW WARNINGS;

LOAD DATA LOCAL INFILE 'data/variant-16/users.csv' INTO TABLE stg_users
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (last_name,first_name,patronymic,login,role);
SHOW WARNINGS;

LOAD DATA LOCAL INFILE 'data/variant-16/orders.csv' INTO TABLE stg_orders
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (order_id,ordered_at,full_name,category,name,manufacturer,size,quantity,unit_price);
SHOW WARNINGS;
