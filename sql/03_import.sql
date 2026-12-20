-- ПМ.11. Защищённая загрузка. Только один успешный перенос в пустые таблицы.
SET NAMES utf8mb4 COLLATE utf8mb4_bin;
SET SESSION sql_mode='STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
DELIMITER $$
CREATE PROCEDURE import_checked()
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION WITH CONSISTENT SNAPSHOT;
  IF EXISTS(SELECT 1 FROM product) OR EXISTS(SELECT 1 FROM stock_item)
     OR EXISTS(SELECT 1 FROM customer) OR EXISTS(SELECT 1 FROM sales_order)
     OR EXISTS(SELECT 1 FROM order_line) OR EXISTS(SELECT 1 FROM size)
     OR EXISTS(SELECT 1 FROM category) OR EXISTS(SELECT 1 FROM subcategory)
     OR EXISTS(SELECT 1 FROM manufacturer) OR EXISTS(SELECT 1 FROM app_role)
  THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target is not empty'; END IF;

  DELETE FROM import_issue;
  -- Для каждого файла сверяем число строк и нумерацию с контрольным набором.
  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value,new_value)
  SELECT 'products.csv',1,'row_count','Проверьте число строк и нумерацию',COUNT(*),'5'
  FROM stg_products HAVING COUNT(*)<>5 OR MIN(source_row)<>2 OR MAX(source_row)<>6;
  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value,new_value)
  SELECT 'sizes.csv',1,'row_count','Проверьте число строк и нумерацию',COUNT(*),'2'
  FROM stg_sizes HAVING COUNT(*)<>2 OR MIN(source_row)<>2 OR MAX(source_row)<>3;
  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value,new_value)
  SELECT 'stock.csv',1,'row_count','Проверьте число строк и нумерацию',COUNT(*),'10'
  FROM stg_stock HAVING COUNT(*)<>10 OR MIN(source_row)<>2 OR MAX(source_row)<>11;
  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value,new_value)
  SELECT 'users.csv',1,'row_count','Проверьте число строк и нумерацию',COUNT(*),'2'
  FROM stg_users HAVING COUNT(*)<>2 OR MIN(source_row)<>2 OR MAX(source_row)<>3;
  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value,new_value)
  SELECT 'orders.csv',1,'row_count','Проверьте число строк и нумерацию',COUNT(*),'1'
  FROM stg_orders HAVING COUNT(*)<>1 OR MIN(source_row)<>2 OR MAX(source_row)<>2;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'model','Проверьте поля модели',s.name
  FROM stg_products s
  WHERE CHAR_LENGTH(TRIM(COALESCE(s.name,'')))=0 OR CHAR_LENGTH(s.name)>200 OR
        CHAR_LENGTH(TRIM(COALESCE(s.manufacturer,'')))=0 OR CHAR_LENGTH(s.manufacturer)>120 OR
        CHAR_LENGTH(TRIM(COALESCE(s.category,'')))=0 OR CHAR_LENGTH(s.category)>120 OR
        CHAR_LENGTH(TRIM(COALESCE(s.subcategory,'')))=0 OR CHAR_LENGTH(s.subcategory)>120 OR CHAR_LENGTH(s.image_path)>255 OR s.description IS NULL OR s.composition IS NULL;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'price','Цена модели должна быть положительной',s.price
  FROM stg_products s
  WHERE COALESCE(s.price,'') NOT REGEXP '^[0-9]{1,10}([.][0-9]{1,2})?$' OR s.price REGEXP '^0+([.]0+)?$';

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'duplicate_product','Повтор модели производителя',CONCAT_WS(' / ',s.name,s.manufacturer)
  FROM stg_products s
  WHERE (SELECT COUNT(*) FROM stg_products d WHERE s.name=d.name AND s.manufacturer=d.manufacturer)>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'size','Проверьте маркировку',s.label
  FROM stg_sizes s
  WHERE CHAR_LENGTH(TRIM(COALESCE(s.label,'')))=0 OR CHAR_LENGTH(s.label)>40;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'duplicate_size','Повтор маркировки',CONCAT_WS(' / ',s.label)
  FROM stg_sizes s
  WHERE (SELECT COUNT(*) FROM stg_sizes d WHERE s.label=d.label)>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'stock_link','Модель или маркировка не найдена однозначно',s.name
  FROM stg_stock s
  WHERE (SELECT COUNT(*) FROM stg_products p WHERE p.name=s.name AND p.manufacturer=s.manufacturer)<>1
     OR (SELECT COUNT(*) FROM stg_sizes z WHERE z.label=s.size)<>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'available','Остаток должен быть целым и неотрицательным',s.available
  FROM stg_stock s
  WHERE COALESCE(s.available,'') NOT REGEXP '^(0|[1-9][0-9]{0,9})$' OR (CHAR_LENGTH(s.available)=10 AND s.available>'2147483647');

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'duplicate_item','Повтор позиции',CONCAT_WS(' / ',s.name,s.manufacturer,s.size)
  FROM stg_stock s
  WHERE (SELECT COUNT(*) FROM stg_stock d WHERE s.name=d.name AND s.manufacturer=d.manufacturer AND s.size=d.size)>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'customer','Проверьте данные клиента',s.login
  FROM stg_users s
  WHERE CHAR_LENGTH(TRIM(COALESCE(s.login,'')))=0 OR CHAR_LENGTH(s.login)>80 OR
        CHAR_LENGTH(TRIM(COALESCE(s.last_name,'')))=0 OR CHAR_LENGTH(s.last_name)>80 OR
        CHAR_LENGTH(TRIM(COALESCE(s.first_name,'')))=0 OR CHAR_LENGTH(s.first_name)>80 OR
        CHAR_LENGTH(TRIM(COALESCE(s.role,'')))=0 OR CHAR_LENGTH(s.role)>80 OR CHAR_LENGTH(s.patronymic)>80;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'duplicate_login','Повтор логина',CONCAT_WS(' / ',s.login)
  FROM stg_users s
  WHERE (SELECT COUNT(*) FROM stg_users d WHERE s.login=d.login)>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'quantity_price','Количество и цена должны быть положительными',CONCAT_WS(' / ',s.quantity,s.unit_price)
  FROM stg_orders s
  WHERE COALESCE(s.quantity,'') NOT REGEXP '^(0|[1-9][0-9]{0,9})$' OR (CHAR_LENGTH(s.quantity)=10 AND s.quantity>'2147483647') OR s.quantity='0' OR
        COALESCE(s.unit_price,'') NOT REGEXP '^[0-9]{1,10}([.][0-9]{1,2})?$' OR s.unit_price REGEXP '^0+([.]0+)?$';

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'order_item','Позиция заказа не найдена однозначно',s.name
  FROM stg_orders s
  WHERE (SELECT COUNT(*) FROM stg_stock i JOIN stg_products p
         ON p.name=i.name AND p.manufacturer=i.manufacturer
         JOIN stg_sizes z ON z.label=i.size
         WHERE i.name=s.name AND i.manufacturer=s.manufacturer
           AND i.size=s.size AND p.category=s.category)<>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'order_customer','ФИО не определяет одного клиента',s.full_name
  FROM stg_orders s
  WHERE (SELECT COUNT(*) FROM stg_users u
      WHERE CONCAT_WS(' ',u.last_name,u.first_name,NULLIF(u.patronymic,''))=s.full_name)<>1;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'order_header','Неверный номер или дата заказа',s.ordered_at
  FROM stg_orders s
  WHERE COALESCE(s.order_id,'') NOT REGEXP '^[1-9][0-9]{0,17}$'
     OR CASE WHEN COALESCE(s.ordered_at,'') REGEXP '^[1-9][0-9]{3}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01]) ([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$'
       THEN CAST(SUBSTRING(s.ordered_at,9,2) AS UNSIGNED)>DAY(LAST_DAY(CONCAT(LEFT(s.ordered_at,7),'-01')))
       ELSE 1 END;

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'header_conflict','Разные клиенты или даты одного заказа',s.order_id
  FROM stg_orders s
  WHERE EXISTS(SELECT 1 FROM stg_orders t WHERE t.order_id=s.order_id
        AND (t.full_name<>s.full_name OR t.ordered_at<>s.ordered_at));

  INSERT INTO import_issue(source_file,source_row,issue_code,reason,old_value)
  SELECT s.source_file,s.source_row,'duplicate_line','Повтор позиции одного заказа',CONCAT_WS(' / ',s.order_id,s.name,s.manufacturer,s.size)
  FROM stg_orders s
  WHERE (SELECT COUNT(*) FROM stg_orders d WHERE s.order_id=d.order_id AND s.name=d.name AND s.manufacturer=d.manufacturer AND s.size=d.size)>1;

  IF EXISTS(SELECT 1 FROM import_issue WHERE disposition='отклонено') THEN
    -- Сохраняем причины отказа. Предметные INSERT ещё не выполнялись.
    COMMIT;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Import rejected';
  END IF;

  INSERT INTO category(name) SELECT DISTINCT category FROM stg_products ORDER BY category;
  INSERT INTO manufacturer(name) SELECT DISTINCT manufacturer FROM stg_products ORDER BY manufacturer;
  INSERT INTO subcategory(category_id,name)
    SELECT DISTINCT c.category_id,p.subcategory FROM stg_products p JOIN category c ON c.name=p.category;
  INSERT INTO size(label) SELECT label FROM stg_sizes ORDER BY source_row;
  INSERT INTO app_role(name) SELECT DISTINCT role FROM stg_users;
  INSERT INTO customer(login,last_name,first_name,patronymic,role_id)
    SELECT u.login,u.last_name,u.first_name,COALESCE(u.patronymic,''),r.role_id
    FROM stg_users u JOIN app_role r ON r.name=u.role ORDER BY u.source_row;
  INSERT INTO product(subcategory_id,manufacturer_id,name,image_path,description,composition,price)
    SELECT b.subcategory_id,m.manufacturer_id,p.name,COALESCE(p.image_path,''),p.description,p.composition,p.price
    FROM stg_products p JOIN category c ON c.name=p.category
    JOIN subcategory b ON b.category_id=c.category_id AND b.name=p.subcategory
    JOIN manufacturer m ON m.name=p.manufacturer ORDER BY p.source_row;
  INSERT INTO stock_item(product_id,size_id,available)
    SELECT p.product_id,z.size_id,s.available
    FROM stg_stock s JOIN manufacturer m ON m.name=s.manufacturer
    JOIN product p ON p.name=s.name AND p.manufacturer_id=m.manufacturer_id
    JOIN size z ON z.label=s.size ORDER BY s.source_row;
  INSERT INTO sales_order(order_id,customer_id,ordered_at)
    SELECT DISTINCT o.order_id,u.customer_id,o.ordered_at
    FROM stg_orders o JOIN customer u
      ON CONCAT_WS(' ',u.last_name,u.first_name,NULLIF(u.patronymic,''))=o.full_name;
  INSERT INTO order_line(order_id,item_id,quantity,unit_price)
    SELECT o.order_id,i.item_id,o.quantity,o.unit_price
    FROM stg_orders o JOIN manufacturer m ON m.name=o.manufacturer
    JOIN product p ON p.name=o.name AND p.manufacturer_id=m.manufacturer_id
    JOIN size z ON z.label=o.size
    JOIN stock_item i ON i.product_id=p.product_id AND i.size_id=z.size_id;

  -- Не допускаем потерь при соединениях и подмены цены покупки текущей.
  IF (SELECT COUNT(*) FROM product)<>(SELECT COUNT(*) FROM stg_products)
    OR (SELECT COUNT(*) FROM size)<>(SELECT COUNT(*) FROM stg_sizes)
    OR (SELECT COUNT(*) FROM customer)<>(SELECT COUNT(*) FROM stg_users)
    OR (SELECT COUNT(*) FROM stock_item)<>(SELECT COUNT(*) FROM stg_stock)
    OR (SELECT COUNT(*) FROM sales_order)<>(SELECT COUNT(DISTINCT order_id) FROM stg_orders)
    OR (SELECT COUNT(*) FROM order_line)<>(SELECT COUNT(*) FROM stg_orders)
    OR (SELECT SUM(available) FROM stock_item)<>(SELECT SUM(CAST(available AS SIGNED)) FROM stg_stock)
    OR (SELECT SUM(quantity*unit_price) FROM order_line)<>
       (SELECT SUM(CAST(quantity AS SIGNED)*CAST(unit_price AS DECIMAL(12,2))) FROM stg_orders)
  THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reconciliation failed'; END IF;
  COMMIT;
END$$
DELIMITER ;
CALL import_checked();
