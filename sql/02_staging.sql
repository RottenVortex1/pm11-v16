-- Исходные значения хранятся текстом до проверки. Строка 1 содержит заголовок.
SET NAMES utf8mb4 COLLATE utf8mb4_bin;

CREATE TABLE stg_products (
  category TEXT, subcategory TEXT, image_path TEXT, name TEXT, manufacturer TEXT, description TEXT, composition TEXT, price TEXT,
  source_file VARCHAR(80) NOT NULL DEFAULT 'products.csv',
  source_row BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY
) ENGINE=InnoDB AUTO_INCREMENT=2;

CREATE TABLE stg_sizes (
  label TEXT,
  source_file VARCHAR(80) NOT NULL DEFAULT 'sizes.csv',
  source_row BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY
) ENGINE=InnoDB AUTO_INCREMENT=2;

CREATE TABLE stg_stock (
  name TEXT, manufacturer TEXT, size TEXT, available TEXT,
  source_file VARCHAR(80) NOT NULL DEFAULT 'stock.csv',
  source_row BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY
) ENGINE=InnoDB AUTO_INCREMENT=2;

CREATE TABLE stg_users (
  last_name TEXT, first_name TEXT, patronymic TEXT, login TEXT, role TEXT,
  source_file VARCHAR(80) NOT NULL DEFAULT 'users.csv',
  source_row BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY
) ENGINE=InnoDB AUTO_INCREMENT=2;

CREATE TABLE stg_orders (
  order_id TEXT, ordered_at TEXT, full_name TEXT, category TEXT, name TEXT, manufacturer TEXT, size TEXT, quantity TEXT, unit_price TEXT,
  source_file VARCHAR(80) NOT NULL DEFAULT 'orders.csv',
  source_row BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY
) ENGINE=InnoDB AUTO_INCREMENT=2;

CREATE TABLE import_issue (
  source_file VARCHAR(80) NOT NULL, source_row BIGINT UNSIGNED NOT NULL,
  issue_code VARCHAR(40) NOT NULL, reason TEXT NOT NULL,
  disposition VARCHAR(20) NOT NULL DEFAULT 'отклонено',
  old_value TEXT, new_value TEXT,
  PRIMARY KEY(source_file,source_row,issue_code)
) ENGINE=InnoDB;
