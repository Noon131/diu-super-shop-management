-- =====================================================================
-- Report queries used by the Sales Report page
-- =====================================================================
USE diu_super_shop;

-- 1. Sales summary for a date range
SELECT COUNT(*) AS invoices, SUM(subtotal) AS gross, SUM(discount) AS discounts,
       SUM(vat) AS vat, SUM(total) AS net, ROUND(AVG(total), 2) AS avg_basket
  FROM invoice
 WHERE invoice_date BETWEEN '2025-11-01' AND '2025-11-30 23:59:59';

-- 2. Top 10 best-selling products
SELECT p.name, SUM(ii.quantity) AS units, SUM(ii.line_total) AS revenue
  FROM invoice_item ii JOIN product p USING (product_id)
 GROUP BY p.product_id, p.name
 ORDER BY units DESC, revenue DESC
 LIMIT 10;

-- 3. Revenue by category
SELECT c.name AS category, SUM(ii.line_total) AS revenue,
       ROUND(100 * SUM(ii.line_total) / (SELECT SUM(line_total) FROM invoice_item), 1) AS share_pct
  FROM invoice_item ii
  JOIN product p  USING (product_id)
  JOIN category c USING (category_id)
 GROUP BY c.category_id, c.name
 ORDER BY revenue DESC;

-- 4. Sales by payment method
SELECT payment_method, COUNT(*) AS invoices, SUM(total) AS amount
  FROM invoice GROUP BY payment_method ORDER BY amount DESC;

-- 5. Cashier performance
SELECT e.name, e.role, COUNT(i.invoice_id) AS invoices, COALESCE(SUM(i.total), 0) AS sales
  FROM employee e LEFT JOIN invoice i USING (employee_id)
 GROUP BY e.employee_id, e.name, e.role
 ORDER BY sales DESC;

-- 6. Top customers (members vs non-members)
SELECT c.name, IF(c.is_member, 'Member', 'Regular') AS type, c.loyalty_pts,
       COUNT(i.invoice_id) AS visits, SUM(i.total) AS spent
  FROM customer c JOIN invoice i USING (customer_id)
 WHERE c.phone <> '00000000000'
 GROUP BY c.customer_id, c.name, c.is_member, c.loyalty_pts
 ORDER BY spent DESC
 LIMIT 5;

-- 7. Hourly traffic (busiest hours)
SELECT HOUR(invoice_date) AS hour, COUNT(*) AS invoices
  FROM invoice GROUP BY HOUR(invoice_date) ORDER BY hour;

-- 8. Products that need reordering
SELECT * FROM v_low_stock ORDER BY stock_qty;

-- 9. Profit per product
SELECT * FROM v_product_profit ORDER BY profit DESC LIMIT 10;

-- 10. Print one invoice (receipt)
SELECT i.invoice_id, i.invoice_date, c.name AS customer, e.name AS cashier,
       p.name AS product, ii.quantity, ii.unit_price, ii.line_total,
       i.subtotal, i.discount, i.vat, i.total, i.payment_method
  FROM invoice i
  JOIN invoice_item ii USING (invoice_id)
  JOIN product p  USING (product_id)
  LEFT JOIN customer c ON c.customer_id = i.customer_id
  JOIN employee e ON e.employee_id = i.employee_id
 WHERE i.invoice_id = 1;

-- 11. Billing counter: sell 2 x Milk 1L to customer 2, cashier 2, paid with bKash
CALL sp_quick_sale(2, 2, 6, 2, 'bKash', @new_invoice);
SELECT * FROM invoice WHERE invoice_id = @new_invoice;
