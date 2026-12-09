-- =====================================================================
-- Triggers, stored procedures and views
-- =====================================================================
USE diu_super_shop;

DELIMITER $$

-- Block a sale when there is not enough stock, then reduce stock.
CREATE TRIGGER trg_item_before_insert
BEFORE INSERT ON invoice_item
FOR EACH ROW
BEGIN
    DECLARE available INT;
    SELECT stock_qty INTO available FROM product WHERE product_id = NEW.product_id FOR UPDATE;
    IF available IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product does not exist';
    ELSEIF available < NEW.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock for this product';
    END IF;
END$$

CREATE TRIGGER trg_item_after_insert
AFTER INSERT ON invoice_item
FOR EACH ROW
BEGIN
    UPDATE product SET stock_qty = stock_qty - NEW.quantity WHERE product_id = NEW.product_id;
END$$

-- Put stock back if an invoice line is removed (e.g. a return).
CREATE TRIGGER trg_item_after_delete
AFTER DELETE ON invoice_item
FOR EACH ROW
BEGIN
    UPDATE product SET stock_qty = stock_qty + OLD.quantity WHERE product_id = OLD.product_id;
END$$

-- Receiving a purchase order adds stock.
CREATE TRIGGER trg_po_received
AFTER UPDATE ON purchase_order
FOR EACH ROW
BEGIN
    IF NEW.received = TRUE AND OLD.received = FALSE THEN
        UPDATE product SET stock_qty = stock_qty + NEW.quantity WHERE product_id = NEW.product_id;
    END IF;
END$$

-- Recalculate invoice totals: 5% member discount, 5% VAT, 1 loyalty point per 100 Tk.
CREATE PROCEDURE sp_finalize_invoice(IN p_invoice_id INT)
BEGIN
    DECLARE v_sub DECIMAL(12,2);
    DECLARE v_member BOOLEAN DEFAULT FALSE;
    DECLARE v_customer INT;
    DECLARE v_disc DECIMAL(12,2);
    DECLARE v_vat DECIMAL(12,2);

    SELECT COALESCE(SUM(line_total), 0) INTO v_sub FROM invoice_item WHERE invoice_id = p_invoice_id;
    SELECT i.customer_id, COALESCE(c.is_member, FALSE) INTO v_customer, v_member
      FROM invoice i LEFT JOIN customer c ON c.customer_id = i.customer_id
     WHERE i.invoice_id = p_invoice_id;

    SET v_disc = IF(v_member, ROUND(v_sub * 0.05, 2), 0);
    SET v_vat  = ROUND((v_sub - v_disc) * 0.05, 2);

    UPDATE invoice
       SET subtotal = v_sub, discount = v_disc, vat = v_vat, total = v_sub - v_disc + v_vat
     WHERE invoice_id = p_invoice_id;

    IF v_customer IS NOT NULL THEN
        UPDATE customer SET loyalty_pts = loyalty_pts + FLOOR((v_sub - v_disc) / 100)
         WHERE customer_id = v_customer;
    END IF;
END$$

-- Sell one product in a single transaction (used by the billing counter).
CREATE PROCEDURE sp_quick_sale(IN p_customer INT, IN p_employee INT, IN p_product INT,
                               IN p_qty INT, IN p_method VARCHAR(10), OUT p_invoice INT)
BEGIN
    DECLARE v_price DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
        INSERT INTO invoice (customer_id, employee_id, payment_method) VALUES (p_customer, p_employee, p_method);
        SET p_invoice = LAST_INSERT_ID();
        SELECT sell_price INTO v_price FROM product WHERE product_id = p_product AND is_active;
        IF v_price IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product not found or inactive';
        END IF;
        INSERT INTO invoice_item (invoice_id, product_id, quantity, unit_price)
        VALUES (p_invoice, p_product, p_qty, v_price);
        CALL sp_finalize_invoice(p_invoice);
    COMMIT;
END$$

DELIMITER ;

-- Products at or below their reorder level.
CREATE OR REPLACE VIEW v_low_stock AS
SELECT p.sku, p.name, c.name AS category, p.stock_qty, p.reorder_level, s.name AS supplier, s.phone
  FROM product p
  JOIN category c ON c.category_id = p.category_id
  LEFT JOIN supplier s ON s.supplier_id = p.supplier_id
 WHERE p.is_active AND p.stock_qty <= p.reorder_level;

-- Daily sales summary.
CREATE OR REPLACE VIEW v_daily_sales AS
SELECT DATE(invoice_date) AS sale_day, COUNT(*) AS invoices,
       SUM(subtotal) AS gross, SUM(discount) AS discounts, SUM(vat) AS vat, SUM(total) AS net
  FROM invoice
 GROUP BY DATE(invoice_date);

-- Profit per product.
CREATE OR REPLACE VIEW v_product_profit AS
SELECT p.sku, p.name, SUM(ii.quantity) AS units_sold,
       SUM(ii.line_total) AS revenue,
       SUM(ii.quantity * p.cost_price) AS cost,
       SUM(ii.line_total) - SUM(ii.quantity * p.cost_price) AS profit
  FROM invoice_item ii
  JOIN product p ON p.product_id = ii.product_id
 GROUP BY p.product_id, p.sku, p.name;
