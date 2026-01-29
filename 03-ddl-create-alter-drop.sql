-- ============================================
-- 3. DDL - CREATE, ALTER, DROP
-- ============================================

-- Create a sample database for demonstration
CREATE DATABASE ddl_demo;
\c ddl_demo

-- ====================
-- CREATE TABLE
-- ====================

-- Basic table creation
CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    hire_date DATE NOT NULL DEFAULT CURRENT_DATE,
    salary DECIMAL(10,2) CHECK (salary > 0),
    department_id INTEGER,
    manager_id INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create table with composite primary key
CREATE TABLE order_items (
    order_id INTEGER,
    product_id INTEGER,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
    discount DECIMAL(10,2) DEFAULT 0.00 CHECK (discount >= 0),
    PRIMARY KEY (order_id, product_id)
);

-- Create table with foreign keys
CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    manager_id INTEGER,
    location VARCHAR(100),
    budget DECIMAL(15,2) DEFAULT 100000.00,
    CONSTRAINT fk_manager FOREIGN KEY (manager_id) 
        REFERENCES employees(employee_id) ON DELETE SET NULL
);

-- Now add foreign key to employees table
ALTER TABLE employees 
ADD CONSTRAINT fk_department 
FOREIGN KEY (department_id) 
REFERENCES departments(department_id) ON DELETE SET NULL;

ALTER TABLE employees 
ADD CONSTRAINT fk_manager 
FOREIGN KEY (manager_id) 
REFERENCES employees(employee_id) ON DELETE SET NULL;

-- Create table with inheritance
CREATE TABLE persons (
    person_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    birth_date DATE,
    email VARCHAR(100)
);

CREATE TABLE employees_persons (
    employee_id SERIAL PRIMARY KEY,
    hire_date DATE NOT NULL,
    salary DECIMAL(10,2),
    department VARCHAR(50)
) INHERITS (persons);

CREATE TABLE customers_persons (
    customer_id SERIAL PRIMARY KEY,
    customer_since DATE DEFAULT CURRENT_DATE,
    loyalty_points INTEGER DEFAULT 0
) INHERITS (persons);

-- Create table with partitions (PostgreSQL 10+)
CREATE TABLE sales (
    sale_id SERIAL,
    sale_date DATE NOT NULL,
    product_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    region VARCHAR(50)
) PARTITION BY RANGE (sale_date);

-- Create partitions
CREATE TABLE sales_2023_q1 PARTITION OF sales
FOR VALUES FROM ('2023-01-01') TO ('2023-04-01');

CREATE TABLE sales_2023_q2 PARTITION OF sales
FOR VALUES FROM ('2023-04-01') TO ('2023-07-01');

CREATE TABLE sales_2023_q3 PARTITION OF sales
FOR VALUES FROM ('2023-07-01') TO ('2023-10-01');

CREATE TABLE sales_2023_q4 PARTITION OF sales
FOR VALUES FROM ('2023-10-01') TO ('2024-01-01');

-- Create table with like (copy structure)
CREATE TABLE employees_backup (LIKE employees INCLUDING ALL);

-- Create table as select (CTAS)
CREATE TABLE high_salary_employees AS
SELECT * FROM employees WHERE salary > 50000;

-- Create table with check constraint
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) CHECK (category IN ('Electronics', 'Clothing', 'Books', 'Food')),
    price DECIMAL(10,2) NOT NULL CHECK (price > 0),
    stock_quantity INTEGER DEFAULT 0 CHECK (stock_quantity >= 0),
    discontinued BOOLEAN DEFAULT FALSE,
    CONSTRAINT unique_product_name UNIQUE (product_name, category)
);

-- ====================
-- CREATE INDEX
-- ====================

-- Create indexes
CREATE INDEX idx_employees_email ON employees(email);
CREATE INDEX idx_employees_department ON employees(department_id);
CREATE INDEX idx_employees_name ON employees(last_name, first_name);
CREATE UNIQUE INDEX idx_unique_employee_email ON employees(LOWER(email));

-- Create partial index
CREATE INDEX idx_active_employees ON employees(salary) WHERE salary > 30000;

-- Create expression index
CREATE INDEX idx_employee_name_lower ON employees(LOWER(first_name));

-- Create index with custom operator class
CREATE INDEX idx_employees_hire_date ON employees(hire_date DESC);

-- Create concurrent index (non-blocking)
CREATE INDEX CONCURRENTLY idx_employees_salary ON employees(salary);

-- ====================
-- CREATE VIEW
-- ====================

-- Create view
CREATE VIEW employee_details AS
SELECT 
    e.employee_id,
    e.first_name || ' ' || e.last_name AS full_name,
    e.email,
    e.hire_date,
    e.salary,
    d.department_name,
    m.first_name || ' ' || m.last_name AS manager_name
FROM employees e
LEFT JOIN departments d ON e.department_id = d.department_id
LEFT JOIN employees m ON e.manager_id = m.employee_id;

-- Create materialized view
CREATE MATERIALIZED VIEW department_salary_summary AS
SELECT 
    d.department_id,
    d.department_name,
    COUNT(e.employee_id) as employee_count,
    AVG(e.salary) as avg_salary,
    SUM(e.salary) as total_salary,
    MIN(e.salary) as min_salary,
    MAX(e.salary) as max_salary
FROM departments d
LEFT JOIN employees e ON d.department_id = e.department_id
GROUP BY d.department_id, d.department_name;

-- Create recursive view
CREATE RECURSIVE VIEW employee_hierarchy AS
SELECT 
    employee_id,
    first_name,
    last_name,
    manager_id,
    1 as level,
    ARRAY[employee_id] as path
FROM employees
WHERE manager_id IS NULL
UNION ALL
SELECT 
    e.employee_id,
    e.first_name,
    e.last_name,
    e.manager_id,
    eh.level + 1,
    eh.path || e.employee_id
FROM employees e
JOIN employee_hierarchy eh ON e.manager_id = eh.employee_id;

-- ====================
-- CREATE SEQUENCE
-- ====================

-- Create sequence
CREATE SEQUENCE order_id_seq
    START WITH 1000
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 10;

-- Use sequence in table
CREATE TABLE orders (
    order_id INTEGER DEFAULT nextval('order_id_seq') PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10,2)
);

-- Create sequence with specific properties
CREATE SEQUENCE invoice_number_seq
    START WITH 1
    INCREMENT BY 1
    MINVALUE 1
    MAXVALUE 999999
    CYCLE  -- Start over when max is reached
    CACHE 20;

-- ====================
-- CREATE TYPE
-- ====================

-- Create enum type
CREATE TYPE order_status AS ENUM ('pending', 'processing', 'shipped', 'delivered', 'cancelled');

-- Create composite type
CREATE TYPE address AS (
    street TEXT,
    city TEXT,
    state CHAR(2),
    zip_code VARCHAR(10),
    country TEXT
);

-- Create range type
CREATE TYPE salary_range AS RANGE (SUBTYPE = DECIMAL);

-- ====================
-- CREATE FUNCTION
-- ====================

-- Create function
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ====================
-- CREATE TRIGGER
-- ====================

-- Create trigger
CREATE TRIGGER update_employees_updated_at
    BEFORE UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at();

-- ====================
-- ALTER TABLE
-- ====================

-- Add column
ALTER TABLE employees 
ADD COLUMN middle_name VARCHAR(50);

ALTER TABLE employees 
ADD COLUMN annual_bonus DECIMAL(10,2) DEFAULT 0.00 CHECK (annual_bonus >= 0);

-- Drop column
ALTER TABLE employees 
DROP COLUMN middle_name;

-- Rename column
ALTER TABLE employees 
RENAME COLUMN phone TO phone_number;

-- Change column data type
ALTER TABLE employees 
ALTER COLUMN phone_number TYPE VARCHAR(30);

-- Set column default value
ALTER TABLE employees 
ALTER COLUMN annual_bonus SET DEFAULT 1000.00;

-- Drop column default
ALTER TABLE employees 
ALTER COLUMN annual_bonus DROP DEFAULT;

-- Set column NOT NULL
ALTER TABLE employees 
ALTER COLUMN phone_number SET NOT NULL;

-- Drop NOT NULL constraint
ALTER TABLE employees 
ALTER COLUMN phone_number DROP NOT NULL;

-- Add check constraint
ALTER TABLE employees 
ADD CONSTRAINT check_salary_range 
CHECK (salary BETWEEN 30000 AND 200000);

-- Drop constraint
ALTER TABLE employees 
DROP CONSTRAINT check_salary_range;

-- Rename table
ALTER TABLE employees 
RENAME TO staff;

ALTER TABLE staff 
RENAME TO employees;

-- Add foreign key constraint
ALTER TABLE order_items
ADD CONSTRAINT fk_product
FOREIGN KEY (product_id) 
REFERENCES products(product_id);

-- Add primary key
ALTER TABLE products
ADD PRIMARY KEY (product_id);

-- Add unique constraint
ALTER TABLE employees
ADD CONSTRAINT unique_employee_email UNIQUE (email);

-- Disable/Enable trigger
ALTER TABLE employees DISABLE TRIGGER update_employees_updated_at;
ALTER TABLE employees ENABLE TRIGGER update_employees_updated_at;

-- Set table owner
ALTER TABLE employees OWNER TO postgres;

-- Set tablespace
ALTER TABLE employees SET TABLESPACE pg_default;

-- Add table comment
COMMENT ON TABLE employees IS 'Stores employee information';

-- Add column comment
COMMENT ON COLUMN employees.salary IS 'Annual salary in USD';

-- ====================
-- ALTER INDEX
-- ====================

-- Rename index
ALTER INDEX idx_employees_email RENAME TO idx_staff_email;

-- Set index tablespace
ALTER INDEX idx_staff_email SET TABLESPACE pg_default;

-- Rebuild index
REINDEX INDEX idx_staff_email;

-- Change index fillfactor
ALTER INDEX idx_staff_email SET (fillfactor = 80);

-- Reset index parameters
ALTER INDEX idx_staff_email RESET (fillfactor);

-- ====================
-- ALTER SEQUENCE
-- ====================

-- Alter sequence
ALTER SEQUENCE order_id_seq 
    RESTART WITH 2000
    INCREMENT BY 2
    MAXVALUE 9999999;

-- Rename sequence
ALTER SEQUENCE order_id_seq RENAME TO purchase_order_seq;

-- Change sequence owner
ALTER SEQUENCE purchase_order_seq OWNER TO postgres;

-- ====================
-- ALTER VIEW
-- ====================

-- Rename view
ALTER VIEW employee_details RENAME TO staff_details;

ALTER VIEW staff_details RENAME TO employee_details;

-- Change view owner
ALTER VIEW employee_details OWNER TO postgres;

-- Set view columns
CREATE OR REPLACE VIEW employee_details AS
SELECT 
    e.employee_id,
    e.first_name || ' ' || e.last_name AS full_name,
    e.email,
    e.hire_date,
    e.salary,
    d.department_name,
    COALESCE(m.first_name || ' ' || m.last_name, 'No Manager') AS manager_name
FROM employees e
LEFT JOIN departments d ON e.department_id = d.department_id
LEFT JOIN employees m ON e.manager_id = m.employee_id;

-- ====================
-- DROP OBJECTS
-- ====================

-- Drop table with cascade (drops dependent objects)
DROP TABLE IF EXISTS employees CASCADE;

-- Drop table restrict (fails if dependencies exist)
DROP TABLE IF EXISTS employees RESTRICT;

-- Drop index
DROP INDEX IF EXISTS idx_staff_email;

-- Drop view
DROP VIEW IF EXISTS employee_details;

-- Drop materialized view
DROP MATERIALIZED VIEW IF EXISTS department_salary_summary;

-- Drop sequence
DROP SEQUENCE IF EXISTS purchase_order_seq;

-- Drop type
DROP TYPE IF EXISTS order_status CASCADE;

-- Drop function
DROP FUNCTION IF EXISTS update_updated_at() CASCADE;

-- Drop trigger
DROP TRIGGER IF EXISTS update_employees_updated_at ON employees;

-- Drop schema
DROP SCHEMA IF EXISTS temp_schema CASCADE;

-- Drop database
-- \c postgres
-- DROP DATABASE IF EXISTS ddl_demo;

-- ====================
-- TEMPORARY TABLES
-- ====================

-- Create temporary table (session-scoped)
CREATE TEMP TABLE temp_sales_data (
    id SERIAL PRIMARY KEY,
    sale_date DATE,
    amount DECIMAL(10,2)
);

-- Create temporary table (transaction-scoped)
CREATE TEMP TABLE temp_products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100)
) ON COMMIT DROP;

-- Create unlogged table (no WAL logging, faster but not crash-safe)
CREATE UNLOGGED TABLE session_data (
    session_id UUID PRIMARY KEY,
    user_id INTEGER,
    data JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ====================
-- TABLE INHERITANCE EXAMPLES
-- ====================

-- Create parent table
CREATE TABLE vehicles (
    vehicle_id SERIAL PRIMARY KEY,
    make VARCHAR(50) NOT NULL,
    model VARCHAR(50) NOT NULL,
    year INTEGER NOT NULL,
    price DECIMAL(10,2)
);

-- Create child tables
CREATE TABLE cars (
    num_doors INTEGER,
    fuel_type VARCHAR(20),
    CHECK (fuel_type IN ('Gasoline', 'Diesel', 'Electric', 'Hybrid'))
) INHERITS (vehicles);

CREATE TABLE trucks (
    payload_capacity DECIMAL(10,2),
    num_axles INTEGER
) INHERITS (vehicles);

CREATE TABLE motorcycles (
    engine_cc INTEGER,
    has_sidecar BOOLEAN DEFAULT FALSE
) INHERITS (vehicles);

-- Insert into child tables
INSERT INTO cars (make, model, year, price, num_doors, fuel_type) VALUES
('Toyota', 'Camry', 2023, 25000.00, 4, 'Gasoline'),
('Tesla', 'Model 3', 2023, 45000.00, 4, 'Electric');

INSERT INTO trucks (make, model, year, price, payload_capacity, num_axles) VALUES
('Ford', 'F-150', 2023, 35000.00, 2000.00, 2);

-- Query parent table (returns all vehicles)
SELECT * FROM vehicles;

-- Query only parent table rows (exclude children)
SELECT * FROM ONLY vehicles;

-- ====================
-- PARTITIONING EXAMPLES
-- ====================

-- Create partitioned table by list
CREATE TABLE customer_regions (
    customer_id SERIAL,
    customer_name VARCHAR(100),
    region VARCHAR(50),
    signup_date DATE
) PARTITION BY LIST (region);

-- Create partitions
CREATE TABLE customers_north PARTITION OF customer_regions
FOR VALUES IN ('North', 'Northeast', 'Northwest');

CREATE TABLE customers_south PARTITION OF customer_regions
FOR VALUES IN ('South', 'Southeast', 'Southwest');

CREATE TABLE customers_east PARTITION OF customer_regions
FOR VALUES IN ('East', 'Midwest');

CREATE TABLE customers_west PARTITION OF customer_regions
FOR VALUES IN ('West', 'Southwest');

CREATE TABLE customers_default PARTITION OF customer_regions
DEFAULT;

-- Create partitioned table by hash
CREATE TABLE user_sessions (
    session_id UUID DEFAULT gen_random_uuid(),
    user_id INTEGER,
    login_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    data JSONB
) PARTITION BY HASH (user_id);

-- Create hash partitions
CREATE TABLE user_sessions_0 PARTITION OF user_sessions
FOR VALUES WITH (MODULUS 4, REMAINDER 0);

CREATE TABLE user_sessions_1 PARTITION OF user_sessions
FOR VALUES WITH (MODULUS 4, REMAINDER 1);

CREATE TABLE user_sessions_2 PARTITION OF user_sessions
FOR VALUES WITH (MODULUS 4, REMAINDER 2);

CREATE TABLE user_sessions_3 PARTITION OF user_sessions
FOR VALUES WITH (MODULUS 4, REMAINDER 3);

-- ====================
-- COMMENTS
-- ====================

-- Add comments to database objects
COMMENT ON DATABASE ddl_demo IS 'Demonstration database for DDL operations';

COMMENT ON TABLE employees IS 'Stores employee master data';

COMMENT ON COLUMN employees.salary IS 'Annual salary in USD, before taxes';

COMMENT ON COLUMN employees.hire_date IS 'Date when employee joined the company';

COMMENT ON CONSTRAINT check_salary_range ON employees IS 'Ensures salary is within reasonable bounds';

COMMENT ON INDEX idx_employees_email IS 'Index for faster email lookups';

COMMENT ON VIEW employee_details IS 'View showing employee details with department and manager info';

-- View comments
SELECT 
    obj_description('employees'::regclass) as table_comment;

SELECT 
    col_description('employees'::regclass, 1) as column_comment;

SELECT 
    description
FROM pg_description
WHERE objoid = 'employees'::regclass;

-- ====================
-- SYSTEM CATALOG QUERIES
-- ====================

-- Get table information
SELECT 
    schemaname,
    tablename,
    tableowner,
    tablespace,
    hasindexes,
    hasrules,
    hastriggers,
    rowsecurity
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;

-- Get column information
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable,
    column_default,
    character_maximum_length,
    numeric_precision,
    numeric_scale
FROM information_schema.columns
WHERE table_schema = 'public'
ORDER BY table_name, ordinal_position;

-- Get constraint information
SELECT 
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type,
    kcu.column_name,
    ccu.table_name as foreign_table,
    ccu.column_name as foreign_column
FROM information_schema.table_constraints tc
LEFT JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
LEFT JOIN information_schema.constraint_column_usage ccu
    ON tc.constraint_name = ccu.constraint_name
WHERE tc.table_schema = 'public'
ORDER BY tc.table_name, tc.constraint_type;

-- Get index information
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- Get view information
SELECT 
    table_schema,
    table_name,
    view_definition,
    is_updatable,
    is_insertable_into,
    is_trigger_updatable,
    is_trigger_deletable,
    is_trigger_insertable_into
FROM information_schema.views
WHERE table_schema = 'public';

-- ====================
-- CLEANUP
-- ====================

-- Drop all created objects (in reverse order of creation)
DROP TRIGGER IF EXISTS update_employees_updated_at ON employees;
DROP FUNCTION IF EXISTS update_updated_at() CASCADE;
DROP VIEW IF EXISTS employee_details CASCADE;
DROP MATERIALIZED VIEW IF EXISTS department_salary_summary;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS employees_persons CASCADE;
DROP TABLE IF EXISTS customers_persons CASCADE;
DROP TABLE IF EXISTS persons CASCADE;
DROP TABLE IF EXISTS sales CASCADE;
DROP TABLE IF EXISTS employees_backup CASCADE;
DROP TABLE IF EXISTS high_salary_employees CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS temp_sales_data;
DROP TABLE IF EXISTS temp_products;
DROP TABLE IF EXISTS session_data;
DROP TABLE IF EXISTS cars CASCADE;
DROP TABLE IF EXISTS trucks CASCADE;
DROP TABLE IF EXISTS motorcycles CASCADE;
DROP TABLE IF EXISTS vehicles CASCADE;
DROP TABLE IF EXISTS customer_regions CASCADE;
DROP TABLE IF EXISTS user_sessions CASCADE;
DROP TYPE IF EXISTS order_status CASCADE;
DROP TYPE IF EXISTS address CASCADE;
DROP TYPE IF EXISTS salary_range CASCADE;
DROP SEQUENCE IF EXISTS order_id_seq;
DROP SEQUENCE IF EXISTS invoice_number_seq;

-- Note: Database drop should be done separately
-- DROP DATABASE ddl_demo;