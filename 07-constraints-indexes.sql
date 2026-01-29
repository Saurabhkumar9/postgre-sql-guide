-- ============================================
-- 7. CONSTRAINTS & INDEXES
-- ============================================

-- Create sample database
CREATE DATABASE constraints_demo;
\c constraints_demo

-- ====================
-- PRIMARY KEY CONSTRAINTS
-- ====================

-- Single column primary key
CREATE TABLE employees (
    emp_id SERIAL PRIMARY KEY,  -- SERIAL + PRIMARY KEY
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    hire_date DATE DEFAULT CURRENT_DATE
);

-- Composite primary key
CREATE TABLE order_items (
    order_id INTEGER,
    product_id INTEGER,
    quantity INTEGER NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, product_id)  -- Composite primary key
);

-- Primary key with custom name
CREATE TABLE departments (
    dept_id INTEGER,
    dept_name VARCHAR(100) NOT NULL,
    CONSTRAINT pk_departments PRIMARY KEY (dept_id)
);

-- Add primary key to existing table
CREATE TABLE projects_temp (
    project_id INTEGER,
    project_name VARCHAR(100)
);

ALTER TABLE projects_temp 
ADD PRIMARY KEY (project_id);

-- ====================
-- FOREIGN KEY CONSTRAINTS
-- ====================

-- Basic foreign key
CREATE TABLE departments2 (
    dept_id SERIAL PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

CREATE TABLE employees2 (
    emp_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    dept_id INTEGER,
    CONSTRAINT fk_employee_department 
        FOREIGN KEY (dept_id) 
        REFERENCES departments2(dept_id)
);

-- Foreign key with ON DELETE actions
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    order_date DATE DEFAULT CURRENT_DATE
);

CREATE TABLE order_details (
    detail_id SERIAL PRIMARY KEY,
    order_id INTEGER,
    product_id INTEGER,
    quantity INTEGER,
    -- CASCADE: Delete order_details when order is deleted
    CONSTRAINT fk_order_details_order 
        FOREIGN KEY (order_id) 
        REFERENCES orders(order_id) 
        ON DELETE CASCADE,
    -- SET NULL: Set product_id to NULL when product is deleted
    CONSTRAINT fk_order_details_product 
        FOREIGN KEY (product_id) 
        REFERENCES products(product_id) 
        ON DELETE SET NULL
);

-- Self-referencing foreign key
CREATE TABLE employees3 (
    emp_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    manager_id INTEGER,
    CONSTRAINT fk_employee_manager 
        FOREIGN KEY (manager_id) 
        REFERENCES employees3(emp_id) 
        ON DELETE SET NULL
);

-- Add foreign key to existing table
ALTER TABLE employees2
ADD CONSTRAINT fk_employee_department2 
    FOREIGN KEY (dept_id) 
    REFERENCES departments2(dept_id) 
    ON UPDATE CASCADE;  -- Update cascades

-- Deferrable constraints
CREATE TABLE invoices (
    invoice_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    amount DECIMAL(10,2),
    paid_date DATE,
    CONSTRAINT chk_paid_date 
        CHECK (paid_date IS NULL OR paid_date >= CURRENT_DATE),
    CONSTRAINT fk_invoice_customer 
        FOREIGN KEY (customer_id) 
        REFERENCES customers(customer_id)
        DEFERRABLE INITIALLY DEFERRED  -- Check at end of transaction
);

-- ====================
-- UNIQUE CONSTRAINTS
-- ====================

-- Single column unique constraint
CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE,  -- Column-level unique
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20)
);

-- Composite unique constraint
CREATE TABLE employee_contacts (
    emp_id INTEGER,
    contact_type VARCHAR(20),
    contact_value VARCHAR(100),
    CONSTRAINT uc_employee_contact 
        UNIQUE (emp_id, contact_type)  -- Same employee can't have duplicate contact types
);

-- Unique constraint with NULL handling
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_code VARCHAR(20) UNIQUE,  -- NULL considered distinct from other NULLs
    product_name VARCHAR(100) NOT NULL,
    sku VARCHAR(50) UNIQUE NOT NULL   -- NULL not allowed
);

-- Add unique constraint to existing table
ALTER TABLE employees
ADD CONSTRAINT uc_employee_email 
    UNIQUE (email);

-- Case-insensitive unique constraint using expression index
CREATE UNIQUE INDEX idx_unique_lower_email 
    ON employees(LOWER(email));

-- ====================
-- CHECK CONSTRAINTS
-- ====================

-- Basic check constraint
CREATE TABLE employees4 (
    emp_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    salary DECIMAL(10,2) NOT NULL,
    hire_date DATE NOT NULL,
    -- Column-level check constraints
    CONSTRAINT chk_salary_positive 
        CHECK (salary > 0),
    CONSTRAINT chk_hire_date_past 
        CHECK (hire_date <= CURRENT_DATE)
);

-- Table-level check constraint
CREATE TABLE orders2 (
    order_id SERIAL PRIMARY KEY,
    order_date DATE NOT NULL,
    ship_date DATE,
    delivery_date DATE,
    -- Table-level check constraint
    CONSTRAINT chk_dates_sequence 
        CHECK (order_date <= ship_date AND ship_date <= delivery_date),
    -- Another table-level constraint
    CONSTRAINT chk_delivery_within_30_days 
        CHECK (delivery_date IS NULL OR delivery_date <= order_date + INTERVAL '30 days')
);

-- Check constraint with subquery (PostgreSQL only)
CREATE TABLE department_budgets (
    dept_id INTEGER PRIMARY KEY,
    budget DECIMAL(15,2) NOT NULL,
    fiscal_year INTEGER NOT NULL,
    CONSTRAINT chk_budget_not_exceed_company 
        CHECK (budget <= (
            SELECT 10000000  -- Example: company total budget
        ))
);

-- Check constraint with pattern matching
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    email VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    CONSTRAINT chk_valid_email 
        CHECK (email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT chk_valid_phone 
        CHECK (phone IS NULL OR phone ~ '^\+?[0-9\s\-\(\)]{10,}$')
);

-- Check constraint with array
CREATE TABLE surveys (
    survey_id SERIAL PRIMARY KEY,
    questions TEXT[],
    max_score INTEGER,
    CONSTRAINT chk_questions_not_empty 
        CHECK (array_length(questions, 1) > 0),
    CONSTRAINT chk_max_score_range 
        CHECK (max_score BETWEEN 1 AND 100)
);

-- Add check constraint to existing table
ALTER TABLE employees4
ADD CONSTRAINT chk_salary_range 
    CHECK (salary BETWEEN 30000 AND 200000);

-- Disable/Enable check constraint
ALTER TABLE employees4 
ALTER CONSTRAINT chk_salary_range NOT DEFERRABLE;  -- Immediate checking

-- ====================
-- NOT NULL CONSTRAINTS
-- ====================

-- Column-level NOT NULL
CREATE TABLE products2 (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    description TEXT,  -- Can be NULL
    price DECIMAL(10,2) NOT NULL,
    in_stock BOOLEAN NOT NULL DEFAULT TRUE
);

-- Add NOT NULL to existing column
ALTER TABLE products2 
ALTER COLUMN description SET NOT NULL;

-- Remove NOT NULL constraint
ALTER TABLE products2 
ALTER COLUMN description DROP NOT NULL;

-- ====================
-- DEFAULT VALUES
-- ====================

-- Column defaults
CREATE TABLE audit_log (
    log_id SERIAL PRIMARY KEY,
    event_type VARCHAR(50) NOT NULL,
    event_data JSONB,
    created_by VARCHAR(100) DEFAULT CURRENT_USER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    attempts INTEGER DEFAULT 0
);

-- Default with expression
CREATE TABLE tasks (
    task_id SERIAL PRIMARY KEY,
    task_name VARCHAR(100) NOT NULL,
    due_date DATE DEFAULT (CURRENT_DATE + INTERVAL '7 days'),
    priority VARCHAR(20) DEFAULT 'medium' 
        CHECK (priority IN ('low', 'medium', 'high'))
);

-- Default using sequence
CREATE SEQUENCE invoice_seq START WITH 1000;

CREATE TABLE invoices2 (
    invoice_id INTEGER DEFAULT nextval('invoice_seq') PRIMARY KEY,
    amount DECIMAL(10,2) NOT NULL
);

-- Change default value
ALTER TABLE tasks 
ALTER COLUMN due_date SET DEFAULT (CURRENT_DATE + INTERVAL '14 days');

-- Remove default
ALTER TABLE tasks 
ALTER COLUMN due_date DROP DEFAULT;

-- ====================
-- EXCLUSION CONSTRAINTS
-- ====================

-- Enable btree_gist extension for exclusion constraints
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- Exclusion constraint for no overlapping reservations
CREATE TABLE room_reservations (
    reservation_id SERIAL PRIMARY KEY,
    room_id INTEGER NOT NULL,
    guest_id INTEGER NOT NULL,
    check_in DATE NOT NULL,
    check_out DATE NOT NULL,
    CONSTRAINT chk_valid_dates 
        CHECK (check_in < check_out),
    -- Exclusion constraint: prevent overlapping reservations for same room
    EXCLUDE USING gist (
        room_id WITH =,
        daterange(check_in, check_out) WITH &&
    )
);

-- Exclusion constraint for no overlapping meetings
CREATE TABLE meetings (
    meeting_id SERIAL PRIMARY KEY,
    room_id INTEGER,
    organizer_id INTEGER,
    start_time TIMESTAMP,
    end_time TIMESTAMP,
    CONSTRAINT chk_meeting_duration 
        CHECK (end_time > start_time AND 
               EXTRACT(EPOCH FROM (end_time - start_time)) <= 3600),  -- Max 1 hour
    EXCLUDE USING gist (
        room_id WITH =,
        tsrange(start_time, end_time) WITH &&
    )
);

-- ====================
-- INDEXES
-- ====================

-- Basic B-tree index
CREATE INDEX idx_employees_last_name 
    ON employees(last_name);

-- Composite index
CREATE INDEX idx_employees_name_department 
    ON employees(last_name, first_name, dept_id);

-- Unique index
CREATE UNIQUE INDEX idx_unique_employee_email 
    ON employees(email);

-- Partial index (on subset of rows)
CREATE INDEX idx_active_employees 
    ON employees(salary) 
    WHERE hire_date > '2020-01-01';

-- Expression index
CREATE INDEX idx_employee_name_lower 
    ON employees(LOWER(first_name));

CREATE INDEX idx_employee_annual_salary 
    ON employees(salary * 12);

-- Hash index (good for equality comparisons)
CREATE INDEX idx_employee_email_hash 
    ON employees USING hash(email);

-- GiST index (Generalized Search Tree)
CREATE INDEX idx_employee_location 
    ON employees USING gist(location);  -- Assuming location is a geometric type

-- GIN index (Generalized Inverted Index)
CREATE INDEX idx_employee_tags 
    ON employees USING gin(tags);  -- Assuming tags is an array or JSONB

-- BRIN index (Block Range INdex) for large tables with sorted data
CREATE INDEX idx_orders_order_date_brin 
    ON orders USING brin(order_date);

-- SP-GiST index (Space-Partitioned GiST)
CREATE INDEX idx_employee_phone_spgist 
    ON employees USING spgist(phone varchar_pattern_ops);

-- Index with included columns (covering index)
CREATE INDEX idx_employee_covering 
    ON employees(dept_id) 
    INCLUDE (first_name, last_name, salary);

-- Index with custom fillfactor
CREATE INDEX idx_employees_hire_date 
    ON employees(hire_date) 
    WITH (fillfactor = 70);

-- Concurrent index creation (non-blocking)
CREATE INDEX CONCURRENTLY idx_employees_salary 
    ON employees(salary);

-- ====================
-- INDEX MAINTENANCE
-- ====================

-- View index information
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- View index usage statistics
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan as index_scans,
    idx_tup_read as tuples_read,
    idx_tup_fetch as tuples_fetched
FROM pg_stat_user_indexes
ORDER BY idx_scan DESC;

-- View unused indexes
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan as index_scans
FROM pg_stat_user_indexes
WHERE idx_scan = 0
ORDER BY schemaname, tablename, indexname;

-- Rebuild index
REINDEX INDEX idx_employees_last_name;

-- Reindex table
REINDEX TABLE employees;

-- Reindex database
REINDEX DATABASE constraints_demo;

-- Update index statistics
ANALYZE employees;

-- Get index size
SELECT 
    pg_size_pretty(pg_relation_size('idx_employees_last_name')) as index_size;

-- Get all indexes for a table
SELECT 
    i.relname as index_name,
    am.amname as index_type,
    idx.indisunique as is_unique,
    idx.indisprimary as is_primary,
    array_to_string(array_agg(a.attname), ', ') as columns
FROM pg_index idx
JOIN pg_class i ON i.oid = idx.indexrelid
JOIN pg_class t ON t.oid = idx.indrelid
JOIN pg_am am ON i.relam = am.oid
JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum = ANY(idx.indkey)
WHERE t.relname = 'employees'
GROUP BY i.relname, am.amname, idx.indisunique, idx.indisprimary;

-- ====================
-- CONSTRAINT MANAGEMENT
-- ====================

-- View constraints
SELECT 
    tc.table_schema,
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type,
    cc.check_clause,
    kcu.column_name,
    ccu.table_name as foreign_table,
    ccu.column_name as foreign_column
FROM information_schema.table_constraints tc
LEFT JOIN information_schema.check_constraints cc 
    ON tc.constraint_name = cc.constraint_name
LEFT JOIN information_schema.key_column_usage kcu 
    ON tc.constraint_name = kcu.constraint_name
LEFT JOIN information_schema.constraint_column_usage ccu 
    ON tc.constraint_name = ccu.constraint_name
WHERE tc.table_schema = 'public'
ORDER BY tc.table_name, tc.constraint_type;

-- Disable/Enable constraints
-- Note: PostgreSQL doesn't have direct disable/enable for constraints
-- Workaround: Drop and recreate, or use triggers

-- Drop constraint
ALTER TABLE employees 
DROP CONSTRAINT IF EXISTS chk_salary_range;

-- Validate constraint (for check constraints added with NOT VALID)
ALTER TABLE employees 
ADD CONSTRAINT chk_salary_range_new 
CHECK (salary BETWEEN 35000 AND 250000) NOT VALID;

ALTER TABLE employees VALIDATE CONSTRAINT chk_salary_range_new;

-- ====================
-- PERFORMANCE CONSIDERATIONS
-- ====================

-- 1. Index selection guidelines
-- - Index columns frequently used in WHERE, JOIN, ORDER BY
-- - Consider composite indexes for multiple column queries
-- - Use partial indexes for filtered queries
-- - Use expression indexes for function-based queries
-- - Consider BRIN for large, sorted tables
-- - Use GIN for array, JSONB, or full-text search

-- 2. Constraint performance
-- - Foreign keys have overhead but maintain referential integrity
-- - Check constraints are cheap and prevent invalid data
-- - Unique constraints automatically create indexes
-- - Exclusion constraints can be expensive but powerful

-- 3. Index maintenance
-- - Regularly analyze tables for statistics
-- - Rebuild bloated indexes
-- - Monitor index usage and remove unused indexes

-- ====================
-- PRACTICAL EXAMPLES
-- ====================

-- Complete example: E-commerce database
CREATE TABLE customers2 (
    customer_id SERIAL PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL 
        CHECK (email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    phone VARCHAR(20) UNIQUE 
        CHECK (phone ~ '^\+?[0-9\s\-\(\)]{10,}$'),
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    date_of_birth DATE 
        CHECK (date_of_birth <= CURRENT_DATE - INTERVAL '18 years'),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) DEFAULT 'active' 
        CHECK (status IN ('active', 'inactive', 'suspended'))
);

CREATE TABLE products3 (
    product_id SERIAL PRIMARY KEY,
    sku VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL CHECK (price > 0),
    cost_price DECIMAL(10,2) NOT NULL CHECK (cost_price >= 0),
    stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    reorder_level INTEGER DEFAULT 10 CHECK (reorder_level >= 0),
    category VARCHAR(100),
    tags TEXT[],
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_profit_margin 
        CHECK (price >= cost_price * 1.1)  -- At least 10% margin
);

CREATE TABLE orders3 (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL 
        REFERENCES customers2(customer_id) ON DELETE RESTRICT,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) DEFAULT 'pending' 
        CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')),
    total_amount DECIMAL(10,2) NOT NULL CHECK (total_amount >= 0),
    shipping_address JSONB NOT NULL,
    billing_address JSONB,
    payment_method VARCHAR(50),
    payment_status VARCHAR(20) DEFAULT 'pending' 
        CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded')),
    CONSTRAINT chk_order_dates 
        CHECK (order_date <= CURRENT_TIMESTAMP),
    CONSTRAINT chk_billing_if_paid 
        CHECK (payment_status != 'paid' OR billing_address IS NOT NULL)
);

CREATE TABLE order_items2 (
    order_id INTEGER NOT NULL 
        REFERENCES orders3(order_id) ON DELETE CASCADE,
    product_id INTEGER NOT NULL 
        REFERENCES products3(product_id) ON DELETE RESTRICT,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
    discount DECIMAL(10,2) DEFAULT 0 CHECK (discount >= 0),
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT chk_discount_limit 
        CHECK (discount <= unit_price * 0.5)  -- Max 50% discount
);

-- Indexes for the e-commerce schema
CREATE INDEX idx_customers_email ON customers2(email);
CREATE INDEX idx_customers_name ON customers2(last_name, first_name);
CREATE INDEX idx_products_sku ON products3(sku);
CREATE INDEX idx_products_category ON products3(category);
CREATE INDEX idx_products_price ON products3(price);
CREATE INDEX idx_orders_customer ON orders3(customer_id);
CREATE INDEX idx_orders_date ON orders3(order_date);
CREATE INDEX idx_orders_status ON orders3(status);
CREATE INDEX idx_order_items_product ON order_items2(product_id);
CREATE INDEX idx_order_items_order ON order_items2(order_id);

-- GIN index for array and JSONB columns
CREATE INDEX idx_products_tags ON products3 USING gin(tags);
CREATE INDEX idx_products_metadata ON products3 USING gin(metadata);
CREATE INDEX idx_orders_shipping_address ON orders3 USING gin(shipping_address);

-- Partial indexes
CREATE INDEX idx_active_products ON products3(product_id) 
    WHERE stock_quantity > 0;
    
CREATE INDEX idx_recent_orders ON orders3(order_id) 
    WHERE order_date > CURRENT_DATE - INTERVAL '90 days';

-- Expression indexes
CREATE INDEX idx_customer_name_lower ON customers2(LOWER(first_name), LOWER(last_name));
CREATE INDEX idx_product_name_search ON products3 USING gin(to_tsvector('english', name));

-- ====================
-- TRANSACTIONAL CONSISTENCY
-- ====================

BEGIN;

-- Insert with constraint checking
INSERT INTO customers2 (email, phone, first_name, last_name) 
VALUES ('test@example.com', '+1234567890', 'John', 'Doe');

INSERT INTO products3 (sku, name, price, cost_price) 
VALUES ('SKU001', 'Test Product', 100.00, 50.00);

INSERT INTO orders3 (customer_id, total_amount, shipping_address) 
VALUES (1, 100.00, '{"street": "123 Main St"}');

INSERT INTO order_items2 (order_id, product_id, quantity, unit_price) 
VALUES (1, 1, 1, 100.00);

-- This will fail due to check constraint
-- INSERT INTO order_items2 (order_id, product_id, quantity, unit_price, discount) 
-- VALUES (1, 1, 1, 100.00, 60.00);  -- 60% discount > 50% limit

COMMIT;

-- ====================
-- MONITORING AND MAINTENANCE
-- ====================

-- Check for constraint violations
SELECT 
    conname as constraint_name,
    conrelid::regclass as table_name,
    confrelid::regclass as referenced_table,
    convalidated as is_valid
FROM pg_constraint 
WHERE connamespace = 'public'::regnamespace 
AND convalidated = false;

-- Check index bloat
SELECT 
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as index_size,
    idx_scan as scans_since_last_stats_reset
FROM pg_stat_user_indexes
ORDER BY pg_relation_size(indexname::regclass) DESC;

-- Check foreign key violations
SELECT 
    ctid,
    *
FROM orders3 o
WHERE NOT EXISTS (
    SELECT 1 
    FROM customers2 c 
    WHERE c.customer_id = o.customer_id
);

-- ====================
-- CLEANUP
-- ====================

-- Drop all objects in reverse order
DROP TABLE IF EXISTS order_items2 CASCADE;
DROP TABLE IF EXISTS orders3 CASCADE;
DROP TABLE IF EXISTS products3 CASCADE;
DROP TABLE IF EXISTS customers2 CASCADE;
DROP TABLE IF EXISTS room_reservations CASCADE;
DROP TABLE IF EXISTS meetings CASCADE;
DROP TABLE IF EXISTS invoices2 CASCADE;
DROP TABLE IF EXISTS tasks CASCADE;
DROP TABLE IF EXISTS audit_log CASCADE;
DROP TABLE IF EXISTS surveys CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS department_budgets CASCADE;
DROP TABLE IF EXISTS orders2 CASCADE;
DROP TABLE IF EXISTS employees4 CASCADE;
DROP TABLE IF EXISTS employee_contacts CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS invoices CASCADE;
DROP TABLE IF EXISTS employees3 CASCADE;
DROP TABLE IF EXISTS order_details CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS employees2 CASCADE;
DROP TABLE IF EXISTS departments2 CASCADE;
DROP TABLE IF EXISTS projects_temp CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP SEQUENCE IF EXISTS invoice_seq;
DROP EXTENSION IF EXISTS btree_gist;

-- Note: Database drop should be done separately
-- DROP DATABASE constraints_demo;