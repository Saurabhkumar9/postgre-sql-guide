-- ============================================
-- 4. DML - INSERT, UPDATE, DELETE
-- ============================================

-- Create sample database
CREATE DATABASE dml_demo;
\c dml_demo

-- Create sample tables
CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    manager_id INTEGER,
    location VARCHAR(100),
    budget DECIMAL(15,2) DEFAULT 100000.00
);

CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    hire_date DATE NOT NULL DEFAULT CURRENT_DATE,
    salary DECIMAL(10,2) CHECK (salary > 0),
    department_id INTEGER REFERENCES departments(department_id) ON DELETE SET NULL,
    manager_id INTEGER REFERENCES employees(employee_id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE projects (
    project_id SERIAL PRIMARY KEY,
    project_name VARCHAR(100) NOT NULL,
    department_id INTEGER REFERENCES departments(department_id),
    start_date DATE,
    end_date DATE,
    budget DECIMAL(15,2),
    status VARCHAR(20) DEFAULT 'active'
);

CREATE TABLE employee_projects (
    employee_id INTEGER REFERENCES employees(employee_id) ON DELETE CASCADE,
    project_id INTEGER REFERENCES projects(project_id) ON DELETE CASCADE,
    role VARCHAR(50),
    hours_assigned INTEGER DEFAULT 0,
    PRIMARY KEY (employee_id, project_id)
);

-- ====================
-- INSERT STATEMENTS
-- ====================

-- Basic INSERT
INSERT INTO departments (department_name, location) VALUES
('Engineering', 'New York'),
('Sales', 'Chicago'),
('Marketing', 'Los Angeles'),
('Human Resources', 'Boston'),
('Finance', 'San Francisco');

-- INSERT with RETURNING clause
INSERT INTO departments (department_name, location, budget) VALUES
('IT Support', 'Austin', 75000.00)
RETURNING department_id, department_name;

-- INSERT with DEFAULT values
INSERT INTO employees (first_name, last_name, email, hire_date, salary) VALUES
('John', 'Doe', 'john.doe@company.com', DEFAULT, 50000.00)
RETURNING employee_id;

-- INSERT multiple rows
INSERT INTO employees (first_name, last_name, email, salary, department_id) VALUES
('Jane', 'Smith', 'jane.smith@company.com', 60000.00, 1),
('Bob', 'Johnson', 'bob.johnson@company.com', 55000.00, 2),
('Alice', 'Williams', 'alice.williams@company.com', 65000.00, 1),
('Charlie', 'Brown', 'charlie.brown@company.com', 45000.00, 3);

-- INSERT with subquery
INSERT INTO employees (first_name, last_name, email, salary, department_id)
SELECT 
    'David' as first_name,
    'Wilson' as last_name,
    'david.wilson@company.com' as email,
    70000.00 as salary,
    department_id
FROM departments 
WHERE department_name = 'Engineering'
RETURNING employee_id;

-- INSERT with ON CONFLICT (upsert)
-- First create a unique constraint
ALTER TABLE employees ADD CONSTRAINT unique_employee_email UNIQUE (email);

-- Try to insert duplicate email
INSERT INTO employees (first_name, last_name, email, salary) VALUES
('John', 'Doe', 'john.doe@company.com', 52000.00)
ON CONFLICT (email) 
DO NOTHING;  -- Silently skip

-- Insert with update on conflict
INSERT INTO employees (first_name, last_name, email, salary) VALUES
('John', 'Doe', 'john.doe@company.com', 52000.00)
ON CONFLICT (email) 
DO UPDATE SET 
    salary = EXCLUDED.salary,
    updated_at = CURRENT_TIMESTAMP
RETURNING employee_id, first_name, last_name, salary;

-- INSERT with ON CONFLICT on constraint name
INSERT INTO employees (first_name, last_name, email, salary) VALUES
('Jane', 'Smith', 'jane.smith@company.com', 62000.00)
ON CONFLICT ON CONSTRAINT unique_employee_email
DO UPDATE SET 
    salary = GREATEST(employees.salary, EXCLUDED.salary),
    updated_at = CURRENT_TIMESTAMP;

-- INSERT from another table
CREATE TABLE new_hires (
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100),
    salary DECIMAL(10,2),
    department_name VARCHAR(100)
);

INSERT INTO new_hires VALUES
('Emma', 'Davis', 'emma.davis@company.com', 48000.00, 'Engineering'),
('Frank', 'Miller', 'frank.miller@company.com', 53000.00, 'Sales');

INSERT INTO employees (first_name, last_name, email, salary, department_id)
SELECT 
    nh.first_name,
    nh.last_name,
    nh.email,
    nh.salary,
    d.department_id
FROM new_hires nh
JOIN departments d ON nh.department_name = d.department_name;

-- INSERT with CTE (Common Table Expression)
WITH new_employee AS (
    SELECT 
        'Grace' as first_name,
        'Taylor' as last_name,
        'grace.taylor@company.com' as email,
        58000.00 as salary,
        4 as department_id
)
INSERT INTO employees (first_name, last_name, email, salary, department_id)
SELECT * FROM new_employee
RETURNING *;

-- INSERT with JSON data
CREATE TABLE employee_json_data (
    data JSONB
);

INSERT INTO employee_json_data (data) VALUES
('{"first_name": "Henry", "last_name": "Clark", "email": "henry.clark@company.com", "salary": 67000, "skills": ["Java", "Python", "SQL"]}'),
('{"first_name": "Ivy", "last_name": "Lewis", "email": "ivy.lewis@company.com", "salary": 59000, "skills": ["Marketing", "SEO", "Analytics"]}');

-- Extract from JSON and insert
INSERT INTO employees (first_name, last_name, email, salary)
SELECT 
    data->>'first_name',
    data->>'last_name',
    data->>'email',
    (data->>'salary')::DECIMAL
FROM employee_json_data;

-- ====================
-- UPDATE STATEMENTS
-- ====================

-- Basic UPDATE
UPDATE employees 
SET salary = salary * 1.10  -- 10% raise
WHERE department_id = 1;  -- Engineering department

-- UPDATE with JOIN
UPDATE employees e
SET salary = salary * 1.05,
    updated_at = CURRENT_TIMESTAMP
FROM departments d
WHERE e.department_id = d.department_id
AND d.department_name = 'Sales';

-- UPDATE with subquery
UPDATE employees 
SET manager_id = (
    SELECT employee_id 
    FROM employees 
    WHERE first_name = 'John' AND last_name = 'Doe'
)
WHERE department_id = 1;

-- UPDATE multiple columns
UPDATE employees 
SET 
    phone = '+1-555-1234',
    updated_at = CURRENT_TIMESTAMP
WHERE email = 'john.doe@company.com';

-- UPDATE with RETURNING
UPDATE employees 
SET salary = salary + 5000
WHERE employee_id = 1
RETURNING employee_id, first_name, last_name, salary;

-- UPDATE with CASE statement
UPDATE employees 
SET salary = CASE 
    WHEN salary < 50000 THEN salary * 1.15  -- 15% raise for low salaries
    WHEN salary BETWEEN 50000 AND 70000 THEN salary * 1.10  -- 10% raise
    ELSE salary * 1.05  -- 5% raise for high salaries
END,
updated_at = CURRENT_TIMESTAMP;

-- UPDATE from another table
CREATE TABLE salary_adjustments (
    employee_id INTEGER PRIMARY KEY,
    adjustment_percent DECIMAL(5,2)
);

INSERT INTO salary_adjustments VALUES
(1, 10.00),
(2, 15.00),
(3, 5.00);

UPDATE employees e
SET salary = salary * (1 + sa.adjustment_percent / 100),
    updated_at = CURRENT_TIMESTAMP
FROM salary_adjustments sa
WHERE e.employee_id = sa.employee_id;

-- UPDATE with window function
UPDATE employees e
SET salary = new_salary
FROM (
    SELECT 
        employee_id,
        salary * (1 + RANK() OVER (ORDER BY salary DESC) * 0.01) as new_salary
    FROM employees
) ranked
WHERE e.employee_id = ranked.employee_id;

-- UPDATE with array operations
ALTER TABLE employees ADD COLUMN skills TEXT[];

UPDATE employees 
SET skills = ARRAY['SQL', 'PostgreSQL']
WHERE employee_id = 1;

UPDATE employees 
SET skills = array_append(skills, 'Python')
WHERE employee_id = 1;

UPDATE employees 
SET skills = array_remove(skills, 'SQL')
WHERE employee_id = 1;

-- UPDATE JSONB column
ALTER TABLE employees ADD COLUMN metadata JSONB DEFAULT '{}';

UPDATE employees 
SET metadata = jsonb_set(
    COALESCE(metadata, '{}'),
    '{employment_type}',
    '"full_time"'
)
WHERE employee_id = 1;

UPDATE employees 
SET metadata = metadata || '{"remote": true, "level": "senior"}'::jsonb
WHERE employee_id = 2;

-- ====================
-- DELETE STATEMENTS
-- ====================

-- Basic DELETE
DELETE FROM new_hires 
WHERE salary < 50000;

-- DELETE with condition
DELETE FROM employees 
WHERE hire_date < '2020-01-01'
RETURNING employee_id, first_name, last_name;

-- DELETE with subquery
DELETE FROM employees 
WHERE department_id IN (
    SELECT department_id 
    FROM departments 
    WHERE location = 'Chicago'
);

-- DELETE using JOIN
DELETE FROM employees e
USING departments d
WHERE e.department_id = d.department_id
AND d.department_name = 'Human Resources';

-- DELETE with CTE
WITH low_performers AS (
    SELECT employee_id
    FROM employees
    WHERE salary < 40000
    AND hire_date < CURRENT_DATE - INTERVAL '2 years'
)
DELETE FROM employees
WHERE employee_id IN (SELECT employee_id FROM low_performers);

-- DELETE all rows (truncate is better for this)
DELETE FROM employee_json_data;

-- DELETE with cascade (via foreign key)
INSERT INTO projects (project_name, department_id, budget) VALUES
('Website Redesign', 1, 50000.00),
('Sales Campaign', 2, 30000.00);

INSERT INTO employee_projects (employee_id, project_id, role) VALUES
(1, 1, 'Lead Developer'),
(2, 1, 'Developer'),
(3, 2, 'Sales Lead');

-- This will delete from employee_projects due to ON DELETE CASCADE
DELETE FROM employees WHERE employee_id = 1;

-- DELETE with ON CONFLICT (actually an INSERT, but showing pattern)
-- This is a DELETE-like operation using INSERT...ON CONFLICT
INSERT INTO employee_archive (employee_id, first_name, last_name, email)
SELECT employee_id, first_name, last_name, email
FROM employees
WHERE employee_id = 2
ON CONFLICT (employee_id) 
DO UPDATE SET 
    archived_at = CURRENT_TIMESTAMP;

-- ====================
-- TRUNCATE
-- ====================

-- TRUNCATE table
TRUNCATE TABLE employee_json_data;

-- TRUNCATE with RESTART IDENTITY
TRUNCATE TABLE new_hires RESTART IDENTITY;

-- TRUNCATE with CASCADE
TRUNCATE TABLE departments CASCADE;  -- Will also truncate employees, projects, etc.

-- TRUNCATE multiple tables
TRUNCATE TABLE employees, projects, employee_projects;

-- ====================
-- MERGE (UPSERT) - PostgreSQL 15+
-- ====================
/*
Note: MERGE was introduced in PostgreSQL 15.
For earlier versions, use INSERT...ON CONFLICT
*/

-- Example of MERGE (if using PostgreSQL 15+)
/*
CREATE TABLE target_table (
    id INT PRIMARY KEY,
    value TEXT,
    updated_at TIMESTAMP
);

CREATE TABLE source_table (
    id INT,
    value TEXT
);

INSERT INTO source_table VALUES
(1, 'source value 1'),
(2, 'source value 2'),
(3, 'source value 3');

MERGE INTO target_table AS target
USING source_table AS source
ON target.id = source.id
WHEN MATCHED THEN
    UPDATE SET 
        value = source.value,
        updated_at = CURRENT_TIMESTAMP
WHEN NOT MATCHED THEN
    INSERT (id, value, updated_at)
    VALUES (source.id, source.value, CURRENT_TIMESTAMP);
*/

-- ====================
-- COPY (Bulk operations)
-- ====================

-- Export data to CSV
COPY employees TO '/tmp/employees.csv' WITH (FORMAT CSV, HEADER);

-- Export specific columns
COPY (SELECT employee_id, first_name, last_name, salary FROM employees) 
TO '/tmp/employee_salaries.csv' WITH (FORMAT CSV, HEADER);

-- Import data from CSV
CREATE TABLE employee_import (
    employee_id INTEGER,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100),
    salary DECIMAL(10,2)
);

-- Copy from CSV file
COPY employee_import FROM '/tmp/employees.csv' WITH (FORMAT CSV, HEADER);

-- Copy with specific columns
COPY employee_import(employee_id, first_name, last_name) 
FROM '/tmp/partial_employees.csv' WITH (FORMAT CSV, HEADER);

-- Copy with delimiter
COPY employees TO '/tmp/employees.tsv' WITH (FORMAT CSV, DELIMITER E'\t', HEADER);

-- Copy with encoding
COPY employees TO '/tmp/employees_utf8.csv' 
WITH (FORMAT CSV, HEADER, ENCODING 'UTF8');

-- Copy with NULL handling
COPY employees TO '/tmp/employees_null.csv' 
WITH (FORMAT CSV, HEADER, NULL 'NULL');

-- ====================
-- BULK OPERATIONS WITH TRANSACTIONS
-- ====================

-- Start transaction
BEGIN;

-- Perform multiple DML operations
INSERT INTO departments (department_name, location) VALUES
('Research', 'Seattle'),
('Development', 'Portland');

UPDATE employees 
SET salary = salary * 1.05 
WHERE department_id IN (1, 2);

DELETE FROM employee_projects 
WHERE project_id IN (
    SELECT project_id 
    FROM projects 
    WHERE status = 'completed'
);

-- Commit transaction
COMMIT;

-- Or rollback on error
BEGIN;
INSERT INTO employees (first_name, last_name, email) VALUES ('Test', 'User', 'test@company.com');
-- Something went wrong
ROLLBACK;

-- ====================
-- UPSERT PATTERNS (Pre-PostgreSQL 15)
-- ====================

-- Method 1: INSERT...ON CONFLICT (shown earlier)

-- Method 2: Using CTE
WITH new_data AS (
    SELECT 100 as employee_id, 'New' as first_name, 'Employee' as last_name, 'new@company.com' as email
),
upsert AS (
    UPDATE employees e
    SET 
        first_name = nd.first_name,
        last_name = nd.last_name,
        email = nd.email,
        updated_at = CURRENT_TIMESTAMP
    FROM new_data nd
    WHERE e.employee_id = nd.employee_id
    RETURNING e.employee_id
)
INSERT INTO employees (employee_id, first_name, last_name, email)
SELECT employee_id, first_name, last_name, email
FROM new_data
WHERE NOT EXISTS (SELECT 1 FROM upsert WHERE upsert.employee_id = new_data.employee_id);

-- Method 3: Using function
CREATE OR REPLACE FUNCTION upsert_employee(
    p_employee_id INTEGER,
    p_first_name VARCHAR(50),
    p_last_name VARCHAR(50),
    p_email VARCHAR(100),
    p_salary DECIMAL(10,2)
) RETURNS VOID AS $$
BEGIN
    UPDATE employees 
    SET 
        first_name = p_first_name,
        last_name = p_last_name,
        email = p_email,
        salary = p_salary,
        updated_at = CURRENT_TIMESTAMP
    WHERE employee_id = p_employee_id;
    
    IF NOT FOUND THEN
        INSERT INTO employees (employee_id, first_name, last_name, email, salary)
        VALUES (p_employee_id, p_first_name, p_last_name, p_email, p_salary);
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Test the function
SELECT upsert_employee(100, 'Function', 'Test', 'function@test.com', 75000.00);

-- ====================
-- PERFORMANCE TIPS
-- ====================

-- 1. Use batch inserts instead of single inserts
-- Bad: 1000 separate INSERT statements
-- Good: Single INSERT with 1000 rows

-- 2. Disable triggers during bulk operations
ALTER TABLE employees DISABLE TRIGGER ALL;
-- Perform bulk operations
ALTER TABLE employees ENABLE TRIGGER ALL;

-- 3. Use COPY for very large data loads

-- 4. Drop indexes before bulk operations, recreate after
DROP INDEX idx_employees_email;
-- Perform bulk operations
CREATE INDEX idx_employees_email ON employees(email);

-- 5. Use transaction for multiple operations

-- 6. Vacuum after large deletes
VACUUM ANALYZE employees;

-- ====================
-- AUDIT TRAIL EXAMPLE
-- ====================

-- Create audit table
CREATE TABLE employee_audit (
    audit_id SERIAL PRIMARY KEY,
    operation CHAR(1) NOT NULL,  -- 'I', 'U', 'D'
    employee_id INTEGER NOT NULL,
    old_data JSONB,
    new_data JSONB,
    changed_by VARCHAR(100) DEFAULT CURRENT_USER,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create trigger function for audit
CREATE OR REPLACE FUNCTION audit_employee_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO employee_audit (operation, employee_id, new_data)
        VALUES ('I', NEW.employee_id, row_to_json(NEW)::jsonb);
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO employee_audit (operation, employee_id, old_data, new_data)
        VALUES ('U', NEW.employee_id, row_to_json(OLD)::jsonb, row_to_json(NEW)::jsonb);
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO employee_audit (operation, employee_id, old_data)
        VALUES ('D', OLD.employee_id, row_to_json(OLD)::jsonb);
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create trigger
CREATE TRIGGER trg_audit_employee
AFTER INSERT OR UPDATE OR DELETE ON employees
FOR EACH ROW EXECUTE FUNCTION audit_employee_changes();

-- Test audit trail
INSERT INTO employees (first_name, last_name, email, salary) VALUES
('Audit', 'Test', 'audit@test.com', 50000.00);

UPDATE employees SET salary = 55000.00 WHERE email = 'audit@test.com';

DELETE FROM employees WHERE email = 'audit@test.com';

-- View audit trail
SELECT * FROM employee_audit;

-- ====================
-- CLEANUP
-- ====================

-- Drop all objects
DROP TRIGGER IF EXISTS trg_audit_employee ON employees;
DROP FUNCTION IF EXISTS audit_employee_changes() CASCADE;
DROP FUNCTION IF EXISTS upsert_employee(INTEGER, VARCHAR, VARCHAR, VARCHAR, DECIMAL) CASCADE;
DROP TABLE IF EXISTS employee_audit CASCADE;
DROP TABLE IF EXISTS employee_import CASCADE;
DROP TABLE IF EXISTS salary_adjustments CASCADE;
DROP TABLE IF EXISTS new_hires CASCADE;
DROP TABLE IF EXISTS employee_json_data CASCADE;
DROP TABLE IF EXISTS employee_projects CASCADE;
DROP TABLE IF EXISTS projects CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS departments CASCADE;

-- Note: Database drop should be done separately
-- DROP DATABASE dml_demo;