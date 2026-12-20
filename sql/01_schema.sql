-- ПМ.11, вариант 16. Выполнить один раз в свободной БД utf8mb4_bin.
SET NAMES utf8mb4 COLLATE utf8mb4_bin;

CREATE TABLE category (
  category_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL UNIQUE CHECK (TRIM(name)<>'')
) ENGINE=InnoDB;

CREATE TABLE subcategory (
  subcategory_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  category_id BIGINT NOT NULL,
  name VARCHAR(120) NOT NULL CHECK (TRIM(name)<>''),
  CONSTRAINT uq_subcategory UNIQUE(category_id,name),
  CONSTRAINT fk_sub_category FOREIGN KEY(category_id) REFERENCES category(category_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE manufacturer (
  manufacturer_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL UNIQUE CHECK (TRIM(name)<>'')
) ENGINE=InnoDB;

-- Маркировку «38–39» нельзя преобразовывать в число.
CREATE TABLE size (
  size_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  label VARCHAR(40) NOT NULL UNIQUE CHECK (TRIM(label)<>'')
) ENGINE=InnoDB;

CREATE TABLE product (
  product_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  subcategory_id BIGINT NOT NULL,
  manufacturer_id BIGINT NOT NULL,
  name VARCHAR(200) NOT NULL CHECK (TRIM(name)<>''),
  image_path VARCHAR(255) NOT NULL DEFAULT '',
  description TEXT NOT NULL,
  composition TEXT NOT NULL,
  price DECIMAL(12,2) NOT NULL CHECK (price>0),
  CONSTRAINT uq_model UNIQUE(name,manufacturer_id),
  CONSTRAINT fk_product_sub FOREIGN KEY(subcategory_id) REFERENCES subcategory(subcategory_id) ON DELETE RESTRICT,
  CONSTRAINT fk_product_maker FOREIGN KEY(manufacturer_id) REFERENCES manufacturer(manufacturer_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE stock_item (
  item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT NOT NULL,
  size_id BIGINT NOT NULL,
  available INT NOT NULL,
  CONSTRAINT uq_product_size UNIQUE(product_id,size_id),
  CONSTRAINT ck_available CHECK (available>=0),
  CONSTRAINT fk_stock_product FOREIGN KEY(product_id) REFERENCES product(product_id) ON DELETE RESTRICT,
  CONSTRAINT fk_stock_size FOREIGN KEY(size_id) REFERENCES size(size_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE app_role (
  role_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL UNIQUE CHECK (TRIM(name)<>'')
) ENGINE=InnoDB;

CREATE TABLE customer (
  customer_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  login VARCHAR(80) NOT NULL UNIQUE CHECK (TRIM(login)<>''),
  last_name VARCHAR(80) NOT NULL,
  first_name VARCHAR(80) NOT NULL,
  patronymic VARCHAR(80) NOT NULL DEFAULT '',
  role_id BIGINT NOT NULL,
  CONSTRAINT fk_customer_role FOREIGN KEY(role_id) REFERENCES app_role(role_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE sales_order (
  order_id BIGINT PRIMARY KEY,
  customer_id BIGINT NOT NULL,
  ordered_at DATETIME NOT NULL,
  CONSTRAINT fk_order_customer FOREIGN KEY(customer_id) REFERENCES customer(customer_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Изменение прайса не должно менять цену уже купленной пары ласт.
CREATE TABLE order_line (
  order_id BIGINT NOT NULL,
  item_id BIGINT NOT NULL,
  quantity INT NOT NULL CHECK (quantity>0),
  unit_price DECIMAL(12,2) NOT NULL CHECK (unit_price>0),
  PRIMARY KEY(order_id,item_id),
  CONSTRAINT fk_line_order FOREIGN KEY(order_id) REFERENCES sales_order(order_id) ON DELETE CASCADE,
  CONSTRAINT fk_line_item FOREIGN KEY(item_id) REFERENCES stock_item(item_id) ON DELETE RESTRICT
) ENGINE=InnoDB;
