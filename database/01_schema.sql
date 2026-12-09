-- =====================================================================
-- DIU Super Shop Management System - database schema (MySQL 8.0)
-- Run in MySQL Workbench or: mysql -u root -p < 01_schema.sql
-- =====================================================================
DROP DATABASE IF EXISTS diu_super_shop;
CREATE DATABASE diu_super_shop CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE diu_super_shop;

CREATE TABLE category (
    category_id   INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL UNIQUE,
    description   VARCHAR(255)
);

CREATE TABLE supplier (
    supplier_id   INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    phone         VARCHAR(20)  NOT NULL,
    email         VARCHAR(100),
    address       VARCHAR(255)
);

CREATE TABLE product (
    product_id    INT AUTO_INCREMENT PRIMARY KEY,
    sku           VARCHAR(20)   NOT NULL UNIQUE,
    name          VARCHAR(100)  NOT NULL,
    category_id   INT           NOT NULL,
    supplier_id   INT,
    cost_price    DECIMAL(10,2) NOT NULL CHECK (cost_price >= 0),
    sell_price    DECIMAL(10,2) NOT NULL CHECK (sell_price >= 0),
    stock_qty     INT           NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    reorder_level INT           NOT NULL DEFAULT 10,
    is_active     BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES category(category_id),
    FOREIGN KEY (supplier_id) REFERENCES supplier(supplier_id) ON DELETE SET NULL
);

CREATE TABLE customer (
    customer_id   INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    phone         VARCHAR(20)  NOT NULL UNIQUE,
    email         VARCHAR(100),
    is_member     BOOLEAN      NOT NULL DEFAULT FALSE,   -- DIU student / staff card
    loyalty_pts   INT          NOT NULL DEFAULT 0,
    joined_on     DATE         NOT NULL DEFAULT (CURRENT_DATE)
);

CREATE TABLE employee (
    employee_id   INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    role          ENUM('Manager','Cashier','Storekeeper') NOT NULL,
    phone         VARCHAR(20)  NOT NULL,
    salary        DECIMAL(10,2) NOT NULL,
    hired_on      DATE NOT NULL
);

CREATE TABLE invoice (
    invoice_id     INT AUTO_INCREMENT PRIMARY KEY,
    customer_id    INT,
    employee_id    INT NOT NULL,
    invoice_date   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    subtotal       DECIMAL(12,2) NOT NULL DEFAULT 0,
    discount       DECIMAL(12,2) NOT NULL DEFAULT 0,
    vat            DECIMAL(12,2) NOT NULL DEFAULT 0,
    total          DECIMAL(12,2) NOT NULL DEFAULT 0,
    payment_method ENUM('Cash','Card','bKash','Nagad') NOT NULL DEFAULT 'Cash',
    FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON DELETE SET NULL,
    FOREIGN KEY (employee_id) REFERENCES employee(employee_id)
);

CREATE TABLE invoice_item (
    invoice_id    INT NOT NULL,
    product_id    INT NOT NULL,
    quantity      INT NOT NULL CHECK (quantity > 0),
    unit_price    DECIMAL(10,2) NOT NULL,
    line_total    DECIMAL(12,2) AS (quantity * unit_price) STORED,
    PRIMARY KEY (invoice_id, product_id),
    FOREIGN KEY (invoice_id) REFERENCES invoice(invoice_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES product(product_id)
);

CREATE TABLE purchase_order (
    po_id         INT AUTO_INCREMENT PRIMARY KEY,
    supplier_id   INT NOT NULL,
    product_id    INT NOT NULL,
    quantity      INT NOT NULL CHECK (quantity > 0),
    unit_cost     DECIMAL(10,2) NOT NULL,
    ordered_on    DATE NOT NULL,
    received      BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (supplier_id) REFERENCES supplier(supplier_id),
    FOREIGN KEY (product_id)  REFERENCES product(product_id)
);

CREATE INDEX idx_invoice_date ON invoice(invoice_date);
CREATE INDEX idx_product_cat  ON product(category_id);
