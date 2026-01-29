-- ============================================
-- 9. TRIGGERS & EVENTS
-- ============================================

-- Create sample database
CREATE DATABASE triggers_demo;
\c triggers_demo

-- ====================
-- BASIC TRIGGERS
-- ====================

-- Create sample tables
CREATE TABLE employees (
    emp_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    salary DECIMAL(10,2) CHECK (salary > 0),
    dept_id INTEGER,
    hire_date DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    version INTEGER DEFAULT 1
);

CREATE TABLE departments (
    dept_id SERIAL PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL UNIQUE,
    manager_id INTEGER,
    budget DECIMAL(15,2)
);

CREATE TABLE salary_history (
    history_id SERIAL PRIMARY KEY,
    emp_id INTEGER REFERENCES employees(emp_id),
    old_salary DECIMAL(10,2),
    new_salary DECIMAL(10,2),
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by VARCHAR(100) DEFAULT CURRENT_USER
);

-- ====================
-- BEFORE TRIGGERS
-- ====================

-- 1. BEFORE INSERT trigger - Set timestamps
CREATE OR REPLACE FUNCTION set_created_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.created_at := CURRENT_TIMESTAMP;
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_set_employee_timestamps
    BEFORE INSERT ON employees
    FOR EACH ROW
    EXECUTE FUNCTION set_created_timestamp();

-- 2. BEFORE UPDATE trigger - Update timestamp and version
CREATE OR REPLACE FUNCTION set_updated_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    NEW.version := OLD.version + 1;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_employee_timestamps
    BEFORE UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION set_updated_timestamp();

-- 3. BEFORE INSERT/UPDATE trigger - Validate data
CREATE OR REPLACE FUNCTION validate_employee_data()
RETURNS TRIGGER AS $$
BEGIN
    -- Ensure email is lowercase
    NEW.email := LOWER(NEW.email);
    
    -- Validate salary increase (max 20% per update)
    IF TG_OP = 'UPDATE' AND NEW.salary > OLD.salary * 1.2 THEN
        RAISE EXCEPTION 'Salary increase cannot exceed 20%% (from % to %)', 
            OLD.salary, NEW.salary;
    END IF;
    
    -- Ensure hire date is not in future
    IF NEW.hire_date > CURRENT_DATE THEN
        RAISE EXCEPTION 'Hire date cannot be in the future';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_employee_data
    BEFORE INSERT OR UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION validate_employee_data();

-- ====================
-- AFTER TRIGGERS
-- ====================

-- 1. AFTER INSERT trigger - Send welcome email (simulated)
CREATE OR REPLACE FUNCTION send_welcome_email()
RETURNS TRIGGER AS $$
BEGIN
    RAISE NOTICE 'Sending welcome email to % at %', 
        NEW.first_name || ' ' || NEW.last_name, NEW.email;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_send_welcome_email
    AFTER INSERT ON employees
    FOR EACH ROW
    EXECUTE FUNCTION send_welcome_email();

-- 2. AFTER UPDATE trigger - Log salary changes
CREATE OR REPLACE FUNCTION log_salary_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.salary IS DISTINCT FROM NEW.salary THEN
        INSERT INTO salary_history (emp_id, old_salary, new_salary)
        VALUES (NEW.emp_id, OLD.salary, NEW.salary);
        
        RAISE NOTICE 'Salary changed for employee %: % -> %', 
            NEW.emp_id, OLD.salary, NEW.salary;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_salary_changes
    AFTER UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION log_salary_changes();

-- 3. AFTER DELETE trigger - Archive deleted employees
CREATE TABLE employees_archive (
    LIKE employees INCLUDING ALL,
    deleted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_by VARCHAR(100) DEFAULT CURRENT_USER
);

CREATE OR REPLACE FUNCTION archive_deleted_employee()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO employees_archive 
    SELECT OLD.*, CURRENT_TIMESTAMP, CURRENT_USER;
    
    RAISE NOTICE 'Employee % archived', OLD.emp_id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_archive_deleted_employee
    AFTER DELETE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION archive_deleted_employee();

-- ====================
-- INSTEAD OF TRIGGERS (for views)
-- ====================

-- Create a view
CREATE VIEW employee_summary AS
SELECT 
    emp_id,
    first_name || ' ' || last_name AS full_name,
    email,
    salary,
    dept_id
FROM employees;

-- INSTEAD OF INSERT trigger for view
CREATE OR REPLACE FUNCTION employee_summary_insert()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO employees (first_name, last_name, email, salary, dept_id)
    VALUES (
        SPLIT_PART(NEW.full_name, ' ', 1),
        SPLIT_PART(NEW.full_name, ' ', 2),
        NEW.email,
        NEW.salary,
        NEW.dept_id
    );
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_employee_summary_insert
    INSTEAD OF INSERT ON employee_summary
    FOR EACH ROW
    EXECUTE FUNCTION employee_summary_insert();

-- ====================
-- STATEMENT-LEVEL TRIGGERS
-- ====================

-- 1. AFTER STATEMENT trigger - Log bulk operations
CREATE TABLE bulk_operations_log (
    log_id SERIAL PRIMARY KEY,
    operation VARCHAR(20),
    table_name VARCHAR(100),
    rows_affected INTEGER,
    executed_by VARCHAR(100),
    executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION log_bulk_operations()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO bulk_operations_log (operation, table_name, rows_affected, executed_by)
    VALUES (TG_OP, TG_TABLE_NAME, TG_NARGS, CURRENT_USER);
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_bulk_employee_operations
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH STATEMENT
    EXECUTE FUNCTION log_bulk_operations();

-- ====================
-- TRIGGER CHAINS & ORDERING
-- ====================

-- Create multiple triggers with different priorities
CREATE OR REPLACE FUNCTION trigger_one()
RETURNS TRIGGER AS $$
BEGIN
    RAISE NOTICE 'Trigger 1 executing';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION trigger_two()
RETURNS TRIGGER AS $$
BEGIN
    RAISE NOTICE 'Trigger 2 executing';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION trigger_three()
RETURNS TRIGGER AS $$
BEGIN
    RAISE NOTICE 'Trigger 3 executing';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers with specific execution order
CREATE TRIGGER trg_employee_before_first
    BEFORE INSERT ON employees
    FOR EACH ROW
    EXECUTE FUNCTION trigger_one();

CREATE TRIGGER trg_employee_before_second
    BEFORE INSERT ON employees
    FOR EACH ROW
    BEFORE trg_employee_before_first  -- This executes BEFORE trigger_one
    EXECUTE FUNCTION trigger_two();

CREATE TRIGGER trg_employee_before_third
    BEFORE INSERT ON employees
    FOR EACH ROW
    AFTER trg_employee_before_first   -- This executes AFTER trigger_one
    EXECUTE FUNCTION trigger_three();

-- ====================
-- CONDITIONAL TRIGGERS
-- ====================

-- Trigger that only fires under certain conditions
CREATE OR REPLACE FUNCTION log_high_salary_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.salary >= 100000 THEN
        RAISE NOTICE 'High salary change detected: Employee % changed from % to %',
            NEW.emp_id, OLD.salary, NEW.salary;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_high_salary_changes
    AFTER UPDATE ON employees
    FOR EACH ROW
    WHEN (NEW.salary >= 100000 OR OLD.salary >= 100000)
    EXECUTE FUNCTION log_high_salary_changes();

-- ====================
-- COMPLEX TRIGGER EXAMPLES
-- ====================

-- 1. Audit trigger with full change tracking
CREATE TABLE employee_audit_trail (
    audit_id SERIAL PRIMARY KEY,
    emp_id INTEGER,
    action VARCHAR(10),
    field_name VARCHAR(50),
    old_value TEXT,
    new_value TEXT,
    changed_by VARCHAR(100),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION audit_employee_changes()
RETURNS TRIGGER AS $$
DECLARE
    col_name TEXT;
    old_val TEXT;
    new_val TEXT;
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO employee_audit_trail (emp_id, action, field_name, new_value, changed_by)
        VALUES (NEW.emp_id, 'INSERT', 'ALL', row_to_json(NEW)::TEXT, CURRENT_USER);
    
    ELSIF TG_OP = 'UPDATE' THEN
        -- Compare each column
        FOR col_name IN 
            SELECT column_name 
            FROM information_schema.columns 
            WHERE table_name = 'employees' 
            AND table_schema = 'public'
        LOOP
            EXECUTE 'SELECT ($1).' || quote_ident(col_name) || '::TEXT' 
            INTO old_val USING OLD;
            
            EXECUTE 'SELECT ($1).' || quote_ident(col_name) || '::TEXT' 
            INTO new_val USING NEW;
            
            IF old_val IS DISTINCT FROM new_val THEN
                INSERT INTO employee_audit_trail 
                    (emp_id, action, field_name, old_value, new_value, changed_by)
                VALUES 
                    (NEW.emp_id, 'UPDATE', col_name, old_val, new_val, CURRENT_USER);
            END IF;
        END LOOP;
    
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO employee_audit_trail (emp_id, action, field_name, old_value, changed_by)
        VALUES (OLD.emp_id, 'DELETE', 'ALL', row_to_json(OLD)::TEXT, CURRENT_USER);
    END IF;
    
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_audit_employee_changes
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION audit_employee_changes();

-- 2. Referential integrity trigger (alternative to foreign keys)
CREATE OR REPLACE FUNCTION check_department_exists()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.dept_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM departments WHERE dept_id = NEW.dept_id) THEN
            RAISE EXCEPTION 'Department % does not exist', NEW.dept_id;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_department
    BEFORE INSERT OR UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION check_department_exists();

-- 3. Business rule trigger: Prevent manager from having too many direct reports
CREATE OR REPLACE FUNCTION check_manager_capacity()
RETURNS TRIGGER AS $$
DECLARE
    report_count INTEGER;
    max_reports CONSTANT INTEGER := 10;
BEGIN
    IF NEW.manager_id IS NOT NULL THEN
        SELECT COUNT(*) INTO report_count
        FROM employees
        WHERE manager_id = NEW.manager_id;
        
        IF report_count >= max_reports THEN
            RAISE EXCEPTION 'Manager % already has % direct reports (max: %)',
                NEW.manager_id, report_count, max_reports;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_manager_capacity
    BEFORE INSERT OR UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION check_manager_capacity();

-- ====================
-- EVENT TRIGGERS (DDL Triggers)
-- ====================

-- Note: Event triggers require superuser privileges
-- Enable extension for event triggers
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- 1. Create function for DDL event trigger
CREATE OR REPLACE FUNCTION log_ddl_events()
RETURNS EVENT_TRIGGER AS $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT * FROM pg_event_trigger_ddl_commands() 
    LOOP
        RAISE NOTICE 'DDL Event: Command=%, Object Type=%, Schema=%, Name=%',
            r.command_tag,
            r.object_type,
            r.schema_name,
            r.object_identity;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 2. Create function for SQL drop events
CREATE OR REPLACE FUNCTION prevent_drop_important_tables()
RETURNS EVENT_TRIGGER AS $$
DECLARE
    obj RECORD;
BEGIN
    FOR obj IN SELECT * FROM pg_event_trigger_dropped_objects()
    LOOP
        IF obj.object_type = 'table' AND obj.object_name IN ('employees', 'departments') THEN
            RAISE EXCEPTION 'Cannot drop important table: %', obj.object_name;
        END IF;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- To create event triggers (requires superuser):
-- CREATE EVENT TRIGGER trg_log_ddl_events
--     ON ddl_command_end
--     EXECUTE FUNCTION log_ddl_events();
-- 
-- CREATE EVENT TRIGGER trg_prevent_drop_important_tables
--     ON sql_drop
--     EXECUTE FUNCTION prevent_drop_important_tables();

-- ====================
-- NOTIFY/LISTEN (Pub/Sub)
-- ====================

-- 1. Trigger to send NOTIFY on employee changes
CREATE OR REPLACE FUNCTION notify_employee_changes()
RETURNS TRIGGER AS $$
DECLARE
    payload JSONB;
BEGIN
    payload := jsonb_build_object(
        'operation', TG_OP,
        'table', TG_TABLE_NAME,
        'old', row_to_json(OLD),
        'new', row_to_json(NEW)
    );
    
    PERFORM pg_notify('employee_changes', payload::TEXT);
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_notify_employee_changes
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION notify_employee_changes();

-- 2. Function to listen for notifications (run in separate session)
-- LISTEN employee_changes;
-- 
-- -- In another session, do:
-- NOTIFY employee_changes, 'Test message';

-- ====================
-- SCHEDULED EVENTS (PG_CRON)
-- ====================

-- Note: Requires pg_cron extension
-- Enable pg_cron extension
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Schedule daily salary report
-- SELECT cron.schedule('daily-salary-report', '0 9 * * *', 
--     'INSERT INTO salary_reports (report_date, total_salary, avg_salary)
--      SELECT CURRENT_DATE, SUM(salary), AVG(salary) FROM employees');

-- Schedule weekly cleanup of old audit records
-- SELECT cron.schedule('weekly-audit-cleanup', '0 0 * * 0', 
--     'DELETE FROM employee_audit_trail 
--      WHERE changed_at < CURRENT_DATE - INTERVAL ''90 days''');

-- ====================
-- TRIGGER MANAGEMENT
-- ====================

-- View all triggers
SELECT 
    tgname as trigger_name,
    relname as table_name,
    tgtype as trigger_type,
    tgenabled as is_enabled,
    tgisinternal as is_internal
FROM pg_trigger
JOIN pg_class ON pg_trigger.tgrelid = pg_class.oid
WHERE relnamespace = 'public'::regnamespace
ORDER BY relname, tgname;

-- View trigger definitions
SELECT 
    proname as function_name,
    prosrc as function_source
FROM pg_proc
WHERE proname LIKE '%trigger%'
AND pronamespace = 'public'::regnamespace;

-- Disable/Enable triggers
-- Disable specific trigger
ALTER TABLE employees DISABLE TRIGGER trg_log_salary_changes;

-- Enable specific trigger
ALTER TABLE employees ENABLE TRIGGER trg_log_salary_changes;

-- Disable all triggers on table
ALTER TABLE employees DISABLE TRIGGER ALL;

-- Enable all triggers on table
ALTER TABLE employees ENABLE TRIGGER ALL;

-- ====================
-- PERFORMANCE CONSIDERATIONS
-- ====================

-- 1. Create optimized audit trigger
CREATE OR REPLACE FUNCTION fast_audit_employee()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO employee_audit_trail (emp_id, action, field_name, new_value)
        VALUES (NEW.emp_id, 'INSERT', 'ALL', row_to_json(NEW)::TEXT);
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO employee_audit_trail (emp_id, action, field_name, old_value, new_value)
        VALUES (NEW.emp_id, 'UPDATE', 'ALL', row_to_json(OLD)::TEXT, row_to_json(NEW)::TEXT);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 2. Use conditional trigger to reduce overhead
CREATE TRIGGER trg_fast_audit_employee
    AFTER INSERT OR UPDATE ON employees
    FOR EACH ROW
    WHEN (NEW.salary > 50000)  -- Only audit high-salary employees
    EXECUTE FUNCTION fast_audit_employee();

-- 3. Create index on audit table for better performance
CREATE INDEX idx_audit_emp_id ON employee_audit_trail(emp_id, changed_at);
CREATE INDEX idx_audit_changed_at ON employee_audit_trail(changed_at);

-- ====================
-- PRACTICAL EXAMPLES
-- ====================

-- Example 1: Inventory management with triggers
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    stock_quantity INTEGER NOT NULL DEFAULT 0,
    reorder_level INTEGER DEFAULT 10,
    last_restocked DATE
);

CREATE TABLE inventory_log (
    log_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id),
    old_quantity INTEGER,
    new_quantity INTEGER,
    change_type VARCHAR(20),
    changed_by VARCHAR(100),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION manage_inventory()
RETURNS TRIGGER AS $$
BEGIN
    -- Log inventory changes
    INSERT INTO inventory_log (product_id, old_quantity, new_quantity, change_type, changed_by)
    VALUES (
        COALESCE(NEW.product_id, OLD.product_id),
        OLD.stock_quantity,
        NEW.stock_quantity,
        TG_OP,
        CURRENT_USER
    );
    
    -- Check reorder level
    IF NEW.stock_quantity <= NEW.reorder_level THEN
        RAISE NOTICE 'Product % (ID: %) needs reordering! Current stock: %',
            NEW.product_name, NEW.product_id, NEW.stock_quantity;
    END IF;
    
    -- Update last_restocked date
    IF TG_OP = 'UPDATE' AND NEW.stock_quantity > OLD.stock_quantity THEN
        NEW.last_restocked := CURRENT_DATE;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_manage_inventory
    AFTER INSERT OR UPDATE ON products
    FOR EACH ROW
    EXECUTE FUNCTION manage_inventory();

-- Example 2: Order processing with triggers
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) DEFAULT 'pending',
    total_amount DECIMAL(10,2)
);

CREATE TABLE order_status_history (
    history_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id),
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION process_order_status()
RETURNS TRIGGER AS $$
BEGIN
    -- Log status changes
    IF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO order_status_history (order_id, old_status, new_status)
        VALUES (NEW.order_id, OLD.status, NEW.status);
        
        -- Send notifications based on status
        CASE NEW.status
            WHEN 'shipped' THEN
                RAISE NOTICE 'Order % has been shipped', NEW.order_id;
            WHEN 'delivered' THEN
                RAISE NOTICE 'Order % has been delivered', NEW.order_id;
            WHEN 'cancelled' THEN
                RAISE NOTICE 'Order % has been cancelled', NEW.order_id;
        END CASE;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_process_order_status
    AFTER UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION process_order_status();

-- ====================
-- TESTING TRIGGERS
-- ====================

-- Insert test data
INSERT INTO departments (dept_name, budget) VALUES
('Engineering', 1000000),
('Sales', 800000),
('Marketing', 600000);

INSERT INTO employees (first_name, last_name, email, salary, dept_id) VALUES
('John', 'Doe', 'john.doe@example.com', 75000, 1),
('Jane', 'Smith', 'jane.smith@example.com', 85000, 2),
('Bob', 'Johnson', 'bob.johnson@example.com', 95000, 1);

-- Test UPDATE trigger
UPDATE employees 
SET salary = 80000 
WHERE emp_id = 1;

-- Test DELETE trigger
DELETE FROM employees 
WHERE emp_id = 3;

-- Test view with INSTEAD OF trigger
INSERT INTO employee_summary (full_name, email, salary, dept_id) 
VALUES ('Alice Brown', 'alice.brown@example.com', 70000, 3);

-- Check audit trails
SELECT * FROM employee_audit_trail ORDER BY changed_at DESC;
SELECT * FROM salary_history;
SELECT * FROM bulk_operations_log;

-- ====================
-- TROUBLESHOOTING
-- ====================

-- 1. Check trigger execution order
SET client_min_messages TO NOTICE;

-- 2. Debug trigger with RAISE NOTICE
CREATE OR REPLACE FUNCTION debug_trigger()
RETURNS TRIGGER AS $$
BEGIN
    RAISE NOTICE 'Trigger: TG_OP=%, TG_TABLE_NAME=%, TG_WHEN=%', 
        TG_OP, TG_TABLE_NAME, TG_WHEN;
    RAISE NOTICE 'OLD: %', row_to_json(OLD);
    RAISE NOTICE 'NEW: %', row_to_json(NEW);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. Check for infinite trigger loops
-- Avoid triggers that cause cascading updates

-- 4. Monitor trigger performance
EXPLAIN ANALYZE 
UPDATE employees 
SET salary = salary * 1.05 
WHERE dept_id = 1;

-- ====================
-- CLEANUP
-- ====================

-- Drop triggers first
DROP TRIGGER IF EXISTS trg_employee_before_third ON employees;
DROP TRIGGER IF EXISTS trg_employee_before_second ON employees;
DROP TRIGGER IF EXISTS trg_employee_before_first ON employees;
DROP TRIGGER IF EXISTS trg_log_high_salary_changes ON employees;
DROP TRIGGER IF EXISTS trg_log_bulk_employee_operations ON employees;
DROP TRIGGER IF EXISTS trg_employee_summary_insert ON employee_summary;
DROP TRIGGER IF EXISTS trg_archive_deleted_employee ON employees;
DROP TRIGGER IF EXISTS trg_log_salary_changes ON employees;
DROP TRIGGER IF EXISTS trg_send_welcome_email ON employees;
DROP TRIGGER IF EXISTS trg_validate_employee_data ON employees;
DROP TRIGGER IF EXISTS trg_update_employee_timestamps ON employees;
DROP TRIGGER IF EXISTS trg_set_employee_timestamps ON employees;
DROP TRIGGER IF EXISTS trg_audit_employee_changes ON employees;
DROP TRIGGER IF EXISTS trg_check_department ON employees;
DROP TRIGGER IF EXISTS trg_check_manager_capacity ON employees;
DROP TRIGGER IF EXISTS trg_notify_employee_changes ON employees;
DROP TRIGGER IF EXISTS trg_fast_audit_employee ON employees;
DROP TRIGGER IF EXISTS trg_manage_inventory ON products;
DROP TRIGGER IF EXISTS trg_process_order_status ON orders;

-- Drop functions
DROP FUNCTION IF EXISTS debug_trigger() CASCADE;
DROP FUNCTION IF EXISTS process_order_status() CASCADE;
DROP FUNCTION IF EXISTS manage_inventory() CASCADE;
DROP FUNCTION IF EXISTS fast_audit_employee() CASCADE;
DROP FUNCTION IF EXISTS notify_employee_changes() CASCADE;
DROP FUNCTION IF EXISTS check_manager_capacity() CASCADE;
DROP FUNCTION IF EXISTS check_department_exists() CASCADE;
DROP FUNCTION IF EXISTS audit_employee_changes() CASCADE;
DROP FUNCTION IF EXISTS log_high_salary_changes() CASCADE;
DROP FUNCTION IF EXISTS trigger_three() CASCADE;
DROP FUNCTION IF EXISTS trigger_two() CASCADE;
DROP FUNCTION IF EXISTS trigger_one() CASCADE;
DROP FUNCTION IF EXISTS log_bulk_operations() CASCADE;
DROP FUNCTION IF EXISTS employee_summary_insert() CASCADE;
DROP FUNCTION IF EXISTS archive_deleted_employee() CASCADE;
DROP FUNCTION IF EXISTS log_salary_changes() CASCADE;
DROP FUNCTION IF EXISTS send_welcome_email() CASCADE;
DROP FUNCTION IF EXISTS set_updated_timestamp() CASCADE;
DROP FUNCTION IF EXISTS set_created_timestamp() CASCADE;
DROP FUNCTION IF EXISTS validate_employee_data() CASCADE;

-- Drop event trigger functions
DROP FUNCTION IF EXISTS prevent_drop_important_tables() CASCADE;
DROP FUNCTION IF EXISTS log_ddl_events() CASCADE;

-- Drop tables
DROP TABLE IF EXISTS order_status_history CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS inventory_log CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS bulk_operations_log CASCADE;
DROP VIEW IF EXISTS employee_summary CASCADE;
DROP TABLE IF EXISTS employees_archive CASCADE;
DROP TABLE IF EXISTS salary_history CASCADE;
DROP TABLE IF EXISTS employee_audit_trail CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP TABLE IF EXISTS employees CASCADE;

-- Drop extensions
DROP EXTENSION IF EXISTS btree_gist;
DROP EXTENSION IF EXISTS pg_cron;

-- Note: Database drop should be done separately
-- DROP DATABASE triggers_demo;