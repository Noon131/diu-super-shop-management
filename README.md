# DIU Super Shop Management System

A database-driven management system for a campus super shop: **inventory**, **billing**, **customers**
and **sales reporting**. The database is designed in **MySQL** (MySQL Workbench) and the front end is
built with **HTML and CSS** (plus a little vanilla JavaScript for interactivity).

Database Management Systems course project, Daffodil International University (team of 5).

## Features

| Module | What it does |
|---|---|
| Dashboard | Revenue, invoice count, low-stock alerts, daily sales chart, recent invoices |
| Inventory | Search, filter by category or stock level, sort columns, add products, restock |
| Billing | Point-of-sale screen: add items, member discount, VAT, stock checks, printable receipt |
| Sales report | Revenue by category and payment method, top products with profit, cashier performance, busiest hours, CSV export |
| Customers | Register customers, DIU member badge, visits, total spent and loyalty points |

### Database highlights

- 8 normalised tables (3NF) with primary/foreign keys, `CHECK` constraints and a generated column.
- **Triggers** keep stock correct: a sale is blocked when stock is too low, stock is reduced after each sale, restored on returns, and increased when a purchase order is received.
- **Stored procedures**: `sp_finalize_invoice` (5% member discount, 5% VAT, loyalty points) and `sp_quick_sale` (a full sale inside a transaction with rollback on error).
- **Views**: `v_low_stock`, `v_daily_sales`, `v_product_profit`.
- 10 report queries in [`database/04_reports.sql`](database/04_reports.sql).

## ER diagram

```mermaid
erDiagram
    CATEGORY ||--o{ PRODUCT : groups
    SUPPLIER ||--o{ PRODUCT : supplies
    SUPPLIER ||--o{ PURCHASE_ORDER : receives
    PRODUCT  ||--o{ PURCHASE_ORDER : "ordered in"
    CUSTOMER ||--o{ INVOICE : places
    EMPLOYEE ||--o{ INVOICE : "bills"
    INVOICE  ||--|{ INVOICE_ITEM : contains
    PRODUCT  ||--o{ INVOICE_ITEM : "sold as"

    CATEGORY { int category_id PK  varchar name }
    SUPPLIER { int supplier_id PK  varchar name  varchar phone }
    PRODUCT  { int product_id PK  varchar sku  int category_id FK  int supplier_id FK  decimal cost_price  decimal sell_price  int stock_qty  int reorder_level }
    CUSTOMER { int customer_id PK  varchar name  varchar phone  bool is_member  int loyalty_pts }
    EMPLOYEE { int employee_id PK  varchar name  enum role  decimal salary }
    INVOICE  { int invoice_id PK  int customer_id FK  int employee_id FK  datetime invoice_date  decimal subtotal  decimal discount  decimal vat  decimal total  enum payment_method }
    INVOICE_ITEM { int invoice_id PK  int product_id PK  int quantity  decimal unit_price  decimal line_total }
    PURCHASE_ORDER { int po_id PK  int supplier_id FK  int product_id FK  int quantity  bool received }
```

## Getting started

### 1. Database (MySQL 8.0+ or MariaDB 10.6+)

In **MySQL Workbench**, open and run the scripts in order, or use the command line:

```bash
mysql -u root -p < database/01_schema.sql
mysql -u root -p < database/02_logic.sql
mysql -u root -p < database/03_seed_data.sql
mysql -u root -p < database/04_reports.sql     # sample reports
```

The seed data has 8 categories, 30 products, 12 customers, 4 employees and 60 invoices (November 2025).
All names and numbers are fictional.

Try the triggers:

```sql
USE diu_super_shop;
CALL sp_quick_sale(2, 2, 6, 2, 'bKash', @id);  -- sell 2 x Milk 1L
SELECT * FROM invoice WHERE invoice_id = @id;
CALL sp_quick_sale(1, 2, 22, 999, 'Cash', @id); -- fails: Not enough stock for this product
```

### 2. Front end

Open `frontend/index.html` in a browser, or serve the folder:

```bash
cd frontend && python -m http.server 8000   # then visit http://localhost:8000
```

The front end ships with a snapshot of the seeded database (`frontend/js/data.js`) and applies the same
pricing rules as the stored procedures, so it runs without a server. New sales, products and customers
are saved in the browser's `localStorage`; use **Reset demo data** in the sidebar to start over.
The repository root `index.html` redirects to the app, so it also works on **GitHub Pages**.

## Project structure

```
database/
  01_schema.sql      tables, keys, constraints, indexes
  02_logic.sql       triggers, stored procedures, views
  03_seed_data.sql   sample data
  04_reports.sql     report queries
frontend/
  index.html         dashboard
  inventory.html     product list and stock
  billing.html       point of sale and receipt
  reports.html       sales report
  customers.html     customer list
  css/style.css      styles
  js/app.js          shared store and helpers
  js/data.js         database snapshot
```

## License

MIT
