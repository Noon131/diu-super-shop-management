<div align="center">

# 🛒 DIU Super Shop Management System

### Inventory, billing, customers and sales reporting for a campus super shop

![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![HTML5](https://img.shields.io/badge/HTML5-E34F26?style=for-the-badge&logo=html5&logoColor=white)
![CSS3](https://img.shields.io/badge/CSS3-1572B6?style=for-the-badge&logo=css3&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-F7DF1E?style=for-the-badge&logo=javascript&logoColor=black)
![License](https://img.shields.io/badge/License-MIT-2ea44f?style=for-the-badge)

🎓 **Database Management Systems Project · Department of CSE · Daffodil International University**

[🌐 Live Demo](https://noon131.github.io/diu-super-shop-management/)

</div>

A database-driven management system for a campus super shop. The database is designed in **MySQL** (MySQL Workbench) with triggers, stored procedures and views, and the front end is built with **HTML and CSS** plus a little vanilla JavaScript.

<div align="center">
<img src="assets/dashboard.png" alt="Dashboard with revenue, invoices, daily sales chart and low-stock alerts" width="100%">
</div>

## 📑 Contents

[Overview](#-overview) · [Gallery](#-gallery) · [Features](#-features) · [How it works](#-how-it-works) · [Database design](#%EF%B8%8F-database-design) · [Installation](#%EF%B8%8F-installation) · [Project structure](#-project-structure) · [Author](#-author) · [License](#-license)

## 📌 Overview

A small shop on campus sells hundreds of items a day. Keeping stock, bills and customer records on paper leads to mistakes. This system keeps all of it in one place:

- A **MySQL database** stores products, customers, employees, invoices and purchase orders, and enforces the business rules itself with triggers and procedures.
- A **web interface** lets the cashier sell, the manager restock and the owner read reports.
- The same pricing rules (member discount, VAT, loyalty points) are used in the database and in the interface.

## 📸 Gallery

### Billing
A point-of-sale screen: add items, apply the DIU member discount and VAT, check stock, and print a receipt.

<img src="assets/billing.png" alt="Billing screen" width="100%">

### Inventory
Search, filter by category or stock level, sort columns, add products and restock.

<img src="assets/inventory.png" alt="Inventory screen" width="100%">

### Sales report
Revenue by category and payment method, top products with profit, cashier performance and busiest hours, with CSV export.

<img src="assets/reports.png" alt="Sales report screen" width="100%">

## ✨ Features

### 📊 Dashboard
- Total revenue, invoice count and average basket
- Daily sales chart for the month
- Low-stock alerts and recent invoices

### 📦 Inventory
- Search and filter by category or stock level
- Sortable product table
- Add products and restock

### 🧾 Billing
- Add items with live stock checks
- 5% DIU member discount and 5% VAT
- Cash, card and bKash payments
- Printable receipt

### 📈 Sales report
- Revenue by category and payment method
- Top products with profit
- Cashier performance and busiest hours
- CSV export

### 👥 Customers
- Register customers with a DIU member badge
- Visits, total spent and loyalty points

## 🔄 How it works

1. The cashier adds items on the **Billing** screen. The stock of each item is checked before it is added.
2. When the sale is confirmed, an invoice and its items are saved.
3. In the database, the trigger `trg_item_before_insert` blocks the sale if stock is too low, and `trg_item_after_insert` reduces stock.
4. `sp_finalize_invoice` applies the member discount, VAT and loyalty points to the invoice.
5. Items below their reorder level appear in **low-stock alerts**. When a purchase order is received, `trg_po_received` adds the stock back.
6. Reports are built from the views `v_daily_sales`, `v_product_profit` and `v_low_stock`.

## 🗄️ Database design

- 8 normalised tables (3NF) with primary and foreign keys, `CHECK` constraints and a generated column
- **Triggers:** block a sale when stock is too low, reduce stock after a sale, restore it on returns, add it when a purchase order is received
- **Stored procedures:** `sp_finalize_invoice` (discount, VAT, loyalty points) and `sp_quick_sale` (a full sale inside a transaction with rollback on error)
- **Views:** `v_low_stock`, `v_daily_sales`, `v_product_profit`
- 10 report queries in [`database/04_reports.sql`](database/04_reports.sql)

### ER diagram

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

## ⚙️ Installation

### Requirements
- MySQL 8.0+ or MariaDB 10.6+ (MySQL Workbench recommended)
- Any modern web browser

### 1. Database

Open and run the scripts in order in **MySQL Workbench**, or use the command line:

```bash
git clone https://github.com/Noon131/diu-super-shop-management.git
cd diu-super-shop-management
mysql -u root -p < database/01_schema.sql
mysql -u root -p < database/02_logic.sql
mysql -u root -p < database/03_seed_data.sql
mysql -u root -p < database/04_reports.sql     # sample reports
```

The seed data has 8 categories, 30 products, 12 customers, 4 employees and 60 invoices (November 2025). All names and numbers are fictional.

Try the triggers:

```sql
USE diu_super_shop;
CALL sp_quick_sale(2, 2, 6, 2, 'bKash', @id);   -- sell 2 x Milk 1L
SELECT * FROM invoice WHERE invoice_id = @id;
CALL sp_quick_sale(1, 2, 22, 999, 'Cash', @id); -- fails: Not enough stock for this product
```

### 2. Front end

Open `frontend/index.html` in a browser, or serve the folder:

```bash
cd frontend && python -m http.server 8000      # then visit http://localhost:8000
```

The front end ships with a snapshot of the seeded database (`frontend/js/data.js`) and applies the same pricing rules as the stored procedures, so it runs without a server. New sales, products and customers are saved in the browser's `localStorage`; use **Reset demo data** in the sidebar to start over.

## 📁 Project structure

```
diu-super-shop-management/
├── database/
│   ├── 01_schema.sql      # Tables, keys, constraints, indexes
│   ├── 02_logic.sql       # Triggers, stored procedures, views
│   ├── 03_seed_data.sql   # Sample data
│   └── 04_reports.sql     # Report queries
├── frontend/
│   ├── index.html         # Dashboard
│   ├── inventory.html     # Product list and stock
│   ├── billing.html       # Point of sale and receipt
│   ├── reports.html       # Sales report
│   ├── customers.html     # Customer list
│   ├── css/style.css
│   └── js/
│       ├── app.js         # Shared store and helpers
│       └── data.js        # Database snapshot
├── assets/                # Pictures used in this README
├── index.html             # Redirects to the app (for GitHub Pages)
└── README.md
```

## 👩‍💻 Author

**Mubas Sera Noon**
Department of CSE, Daffodil International University
[GitHub @Noon131](https://github.com/Noon131) · [Portfolio](https://noon131.github.io)

Repository maintained by **Mubas Sera Noon**: [GitHub @Noon131](https://github.com/Noon131)

📦 **Repository:** <https://github.com/Noon131/diu-super-shop-management>

```bash
git clone https://github.com/Noon131/diu-super-shop-management.git
```

## 📜 License

Released under the [MIT License](LICENSE).

<div align="center">
<sub>DIU Super Shop Management System: every sale, every item, in one place.</sub>
</div>
