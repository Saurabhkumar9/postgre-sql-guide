-- ============================================
-- 8. FUNCTIONS & PROCEDURES
-- ============================================

-- Create sample database
CREATE DATABASE functions_demo;
\c functions_demo

-- ====================
-- SCALAR FUNCTIONS
-- ====================

-- Create a simple scalar function
CREATE OR REPLACE FUNCTION get_full_name(
    first_name VARCHAR, 
    last_name VARCHAR
) 
RETURNS VARCHAR 
AS $$
BEGIN
    RETURN first_name || ' ' || last_name;
END;
$$ LANGUAGE plpgsql;

-- Use the scalar function
SELECT 
    get_full_name('John', 'Doe') as full_name,
    get_full_name('Jane', 'Smith') as another_name;

-- Function with default parameters
CREATE OR REPLACE FUNCTION calculate_discount(
    price DECIMAL,
    discount_rate DECIMAL DEFAULT 0.1,
    min_price DECIMAL DEFAULT 0
) 
RETURNS DECIMAL 
AS $$
DECLARE
    discounted_price DECIMAL;
BEGIN
    discounted_price := price * (1 - discount_rate);
    
    IF discounted_price < min_price THEN
        RETURN min_price;
    END IF;
    
    RETURN discounted_price;
END;
$$ LANGUAGE plpgsql;

-- Test discount function
SELECT 
    calculate_discount(100.00) as default_discount,
    calculate_discount(100.00, 0.2) as twenty_percent,
    calculate_discount(100.00, 0.5, 60.00) as half_with_min;

-- Function with multiple return values using OUT parameters
CREATE OR REPLACE FUNCTION get_employee_stats(
    OUT total_count INTEGER,
    OUT avg_salary DECIMAL,
    OUT max_salary DECIMAL,
    OUT min_salary DECIMAL
) 
AS $$
BEGIN
    SELECT 
        COUNT(*),
        AVG(salary),
        MAX(salary),
        MIN(salary)
    INTO total_count, avg_salary, max_salary, min_salary
    FROM employees;
END;
$$ LANGUAGE plpgsql;

-- ====================
-- TABLE FUNCTIONS
-- ====================

-- Create sample tables
CREATE TABLE employees (
    emp_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    salary DECIMAL(10,2),
    hire_date DATE,
    dept_id INTEGER
);

CREATE TABLE departments (
    dept_id SERIAL PRIMARY KEY,
    dept_name VARCHAR(100),
    location VARCHAR(100)
);

INSERT INTO departments (dept_name, location) VALUES
('Engineering', 'New York'),
('Sales', 'Chicago'),
('Marketing', 'Los Angeles');

INSERT INTO employees (first_name, last_name, salary, hire_date, dept_id) VALUES
('John', 'Doe', 75000, '2020-01-15', 1),
('Jane', 'Smith', 82000, '2019-03-22', 2),
('Robert', 'Johnson', 68000, '2021-06-10', 1),
('Emily', 'Williams', 92000, '2018-08-30', 3),
('Michael', 'Brown', 62000, '2022-01-15', 1);

-- Function returning a table
CREATE OR REPLACE FUNCTION get_employees_by_dept(
    department_id INTEGER
) 
RETURNS TABLE (
    employee_id INTEGER,
    full_name VARCHAR(101),
    salary DECIMAL(10,2),
    hire_date DATE
) 
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        e.emp_id,
        e.first_name || ' ' || e.last_name,
        e.salary,
        e.hire_date
    FROM employees e
    WHERE e.dept_id = department_id;
END;
$$ LANGUAGE plpgsql;

-- Use table function
SELECT * FROM get_employees_by_dept(1);

-- Function returning table with dynamic SQL
CREATE OR REPLACE FUNCTION search_employees(
    search_pattern VARCHAR
) 
RETURNS TABLE (
    emp_id INTEGER,
    full_name VARCHAR(101),
    dept_name VARCHAR(100),
    salary DECIMAL(10,2)
) 
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        e.emp_id,
        e.first_name || ' ' || e.last_name,
        d.dept_name,
        e.salary
    FROM employees e
    JOIN departments d ON e.dept_id = d.dept_id
    WHERE e.first_name ILIKE '%' || search_pattern || '%'
       OR e.last_name ILIKE '%' || search_pattern || '%'
       OR d.dept_name ILIKE '%' || search_pattern || '%';
END;
$$ LANGUAGE plpgsql;

-- Test search function
SELECT * FROM search_employees('john');

-- ====================
-- AGGREGATE FUNCTIONS
-- ====================

-- Create custom aggregate function
-- Step 1: Create state transition function
CREATE OR REPLACE FUNCTION weighted_avg_state(
    state NUMERIC[],
    value NUMERIC,
    weight NUMERIC
)
RETURNS NUMERIC[]
AS $$
BEGIN
    IF state IS NULL THEN
        RETURN ARRAY[value * weight, weight];
    ELSE
        RETURN ARRAY[state[1] + value * weight, state[2] + weight];
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Step 2: Create final function
CREATE OR REPLACE FUNCTION weighted_avg_final(
    state NUMERIC[]
)
RETURNS NUMERIC
AS $$
BEGIN
    IF state[2] = 0 THEN
        RETURN NULL;
    END IF;
    RETURN state[1] / state[2];
END;
$$ LANGUAGE plpgsql;

-- Step 3: Create aggregate
CREATE AGGREGATE weighted_avg(NUMERIC, NUMERIC) (
    SFUNC = weighted_avg_state,
    STYPE = NUMERIC[],
    FINALFUNC = weighted_avg_final,
    INITCOND = '{0,0}'
);

-- Test custom aggregate
SELECT 
    dept_id,
    weighted_avg(salary, 1.0) as simple_avg,
    weighted_avg(salary, 
        CASE 
            WHEN hire_date < '2020-01-01' THEN 2.0  -- Weight experienced employees more
            ELSE 1.0 
        END) as weighted_avg
FROM employees
GROUP BY dept_id;

-- ====================
-- WINDOW FUNCTIONS
-- ====================

-- Create custom window function
CREATE OR REPLACE FUNCTION running_total_state(
    prev NUMERIC,
    current NUMERIC
)
RETURNS NUMERIC
AS $$
BEGIN
    RETURN COALESCE(prev, 0) + current;
END;
$$ LANGUAGE plpgsql;

-- Create window aggregate
CREATE AGGREGATE running_total(NUMERIC) (
    SFUNC = running_total_state,
    STYPE = NUMERIC,
    INITCOND = '0'
);

-- Test custom window function
SELECT 
    emp_id,
    first_name,
    salary,
    running_total(salary) OVER (ORDER BY hire_date) as cumulative_salary
FROM employees
ORDER BY hire_date;

-- ====================
-- PROCEDURES
-- ====================

-- Create a procedure (PostgreSQL 11+)
CREATE OR REPLACE PROCEDURE update_employee_salary(
    employee_id INTEGER,
    new_salary DECIMAL,
    INOUT message VARCHAR DEFAULT ''
)
AS $$
DECLARE
    old_salary DECIMAL;
BEGIN
    -- Get old salary
    SELECT salary INTO old_salary
    FROM employees
    WHERE emp_id = employee_id;
    
    IF NOT FOUND THEN
        message := 'Employee not found';
        RETURN;
    END IF;
    
    -- Update salary
    UPDATE employees
    SET salary = new_salary
    WHERE emp_id = employee_id;
    
    -- Set output message
    message := 'Salary updated from ' || old_salary || ' to ' || new_salary;
    
    -- Log the change (simulated)
    RAISE NOTICE 'Employee % salary changed: % to %', 
        employee_id, old_salary, new_salary;
    
    COMMIT;
END;
$$ LANGUAGE plpgsql;

-- Call procedure
CALL update_employee_salary(1, 80000.00);

-- Procedure with transaction control
CREATE OR REPLACE PROCEDURE transfer_employee(
    employee_id INTEGER,
    new_dept_id INTEGER,
    INOUT success BOOLEAN DEFAULT FALSE,
    INOUT message VARCHAR DEFAULT ''
)
AS $$
DECLARE
    old_dept_id INTEGER;
BEGIN
    -- Start transaction
    BEGIN
        -- Get current department
        SELECT dept_id INTO old_dept_id
        FROM employees
        WHERE emp_id = employee_id;
        
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Employee not found';
        END IF;
        
        -- Check if new department exists
        PERFORM 1 FROM departments WHERE dept_id = new_dept_id;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Department not found';
        END IF;
        
        -- Update employee department
        UPDATE employees
        SET dept_id = new_dept_id
        WHERE emp_id = employee_id;
        
        -- Log the transfer
        INSERT INTO employee_transfers (emp_id, old_dept_id, new_dept_id, transfer_date)
        VALUES (employee_id, old_dept_id, new_dept_id, CURRENT_DATE);
        
        -- Set output values
        success := TRUE;
        message := 'Employee transferred from department ' || 
                   old_dept_id || ' to ' || new_dept_id;
        
        COMMIT;
        
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            success := FALSE;
            message := 'Transfer failed: ' || SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Create transfer log table
CREATE TABLE employee_transfers (
    transfer_id SERIAL PRIMARY KEY,
    emp_id INTEGER REFERENCES employees(emp_id),
    old_dept_id INTEGER,
    new_dept_id INTEGER,
    transfer_date DATE DEFAULT CURRENT_DATE
);

-- ====================
-- FUNCTION OVERLOADING
-- ====================

-- Overloaded function: Different parameter types
CREATE OR REPLACE FUNCTION calculate_bonus(
    salary DECIMAL,
    performance_rating INTEGER
) 
RETURNS DECIMAL 
AS $$
BEGIN
    RETURN salary * performance_rating * 0.01;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION calculate_bonus(
    salary DECIMAL,
    years_of_service INTEGER,
    is_manager BOOLEAN
) 
RETURNS DECIMAL 
AS $$
DECLARE
    bonus_rate DECIMAL;
BEGIN
    bonus_rate := years_of_service * 0.01;
    
    IF is_manager THEN
        bonus_rate := bonus_rate + 0.05;
    END IF;
    
    RETURN salary * bonus_rate;
END;
$$ LANGUAGE plpgsql;

-- Test overloaded functions
SELECT 
    calculate_bonus(75000, 4) as performance_bonus,
    calculate_bonus(75000, 3, TRUE) as service_bonus;

-- ====================
-- POLYMORPHIC FUNCTIONS
-- ====================

-- Polymorphic function (anyelement)
CREATE OR REPLACE FUNCTION get_max_value(
    a ANYELEMENT,
    b ANYELEMENT
)
RETURNS ANYELEMENT
AS $$
BEGIN
    IF a > b THEN
        RETURN a;
    ELSE
        RETURN b;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Test polymorphic function
SELECT 
    get_max_value(10, 20) as max_int,
    get_max_value(10.5, 20.3) as max_float,
    get_max_value('apple', 'banana') as max_string;

-- Polymorphic function with arrays
CREATE OR REPLACE FUNCTION array_contains(
    arr ANYARRAY,
    element ANYELEMENT
)
RETURNS BOOLEAN
AS $$
BEGIN
    RETURN element = ANY(arr);
END;
$$ LANGUAGE plpgsql;

-- Test array function
SELECT 
    array_contains(ARRAY[1,2,3,4,5], 3) as contains_int,
    array_contains(ARRAY['apple','banana','orange'], 'banana') as contains_string;

-- ====================
-- SECURITY DEFINER FUNCTIONS
-- ====================

-- Function that runs with definer's privileges
CREATE OR REPLACE FUNCTION get_employee_sensitive_data(
    employee_id INTEGER
)
RETURNS TABLE (
    emp_id INTEGER,
    full_name VARCHAR(101),
    salary DECIMAL(10,2),
    hire_date DATE
)
SECURITY DEFINER  -- Runs with function owner's privileges
SET search_path = public  -- Set search path for security
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        e.emp_id,
        e.first_name || ' ' || e.last_name,
        e.salary,
        e.hire_date
    FROM employees e
    WHERE e.emp_id = employee_id;
END;
$$ LANGUAGE plpgsql;

-- Function with SECURITY INVOKER (default)
CREATE OR REPLACE FUNCTION get_public_employee_data(
    employee_id INTEGER
)
RETURNS TABLE (
    emp_id INTEGER,
    full_name VARCHAR(101),
    hire_date DATE
)
SECURITY INVOKER  -- Runs with caller's privileges
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        e.emp_id,
        e.first_name || ' ' || e.last_name,
        e.hire_date
    FROM employees e
    WHERE e.emp_id = employee_id;
END;
$$ LANGUAGE plpgsql;

-- ====================
-- RECURSIVE FUNCTIONS
-- ====================

-- Recursive function to calculate factorial
CREATE OR REPLACE FUNCTION factorial(
    n INTEGER
)
RETURNS BIGINT
AS $$
BEGIN
    IF n <= 1 THEN
        RETURN 1;
    ELSE
        RETURN n * factorial(n - 1);
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Test factorial function
SELECT 
    factorial(1) as fact_1,
    factorial(5) as fact_5,
    factorial(10) as fact_10;

-- Recursive function for Fibonacci sequence
CREATE OR REPLACE FUNCTION fibonacci(
    n INTEGER
)
RETURNS INTEGER
AS $$
BEGIN
    IF n <= 1 THEN
        RETURN n;
    ELSE
        RETURN fibonacci(n - 1) + fibonacci(n - 2);
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Test Fibonacci (note: inefficient for large n)
SELECT fibonacci(10) as fib_10;

-- Optimized Fibonacci with memoization
CREATE OR REPLACE FUNCTION fibonacci_memo(
    n INTEGER,
    memo INTEGER[] DEFAULT ARRAY[]::INTEGER[]
)
RETURNS INTEGER
AS $$
DECLARE
    result INTEGER;
BEGIN
    -- Check if already computed
    IF array_length(memo, 1) >= n + 1 AND memo[n + 1] IS NOT NULL THEN
        RETURN memo[n + 1];
    END IF;
    
    -- Compute Fibonacci
    IF n <= 1 THEN
        result := n;
    ELSE
        result := fibonacci_memo(n - 1, memo) + fibonacci_memo(n - 2, memo);
    END IF;
    
    -- Store in memo array
    memo := array_append(memo, result);
    
    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- ====================
-- TRIGGER FUNCTIONS
-- ====================

-- Function for BEFORE INSERT trigger
CREATE OR REPLACE FUNCTION set_created_timestamp()
RETURNS TRIGGER 
AS $$
BEGIN
    NEW.created_at := CURRENT_TIMESTAMP;
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function for BEFORE UPDATE trigger
CREATE OR REPLACE FUNCTION set_updated_timestamp()
RETURNS TRIGGER 
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function for audit trigger
CREATE OR REPLACE FUNCTION audit_employee_changes()
RETURNS TRIGGER 
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO employee_audit (emp_id, action, old_data, new_data, changed_by, changed_at)
        VALUES (NEW.emp_id, 'INSERT', NULL, row_to_json(NEW), CURRENT_USER, CURRENT_TIMESTAMP);
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO employee_audit (emp_id, action, old_data, new_data, changed_by, changed_at)
        VALUES (NEW.emp_id, 'UPDATE', row_to_json(OLD), row_to_json(NEW), CURRENT_USER, CURRENT_TIMESTAMP);
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO employee_audit (emp_id, action, old_data, new_data, changed_by, changed_at)
        VALUES (OLD.emp_id, 'DELETE', row_to_json(OLD), NULL, CURRENT_USER, CURRENT_TIMESTAMP);
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create audit table
CREATE TABLE employee_audit (
    audit_id SERIAL PRIMARY KEY,
    emp_id INTEGER,
    action VARCHAR(10),
    old_data JSONB,
    new_data JSONB,
    changed_by VARCHAR(100),
    changed_at TIMESTAMP
);

-- Add timestamps to employees table
ALTER TABLE employees 
ADD COLUMN created_at TIMESTAMP,
ADD COLUMN updated_at TIMESTAMP;

-- Create triggers
CREATE TRIGGER trg_set_employee_timestamps
    BEFORE INSERT ON employees
    FOR EACH ROW
    EXECUTE FUNCTION set_created_timestamp();

CREATE TRIGGER trg_update_employee_timestamps
    BEFORE UPDATE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION set_updated_timestamp();

CREATE TRIGGER trg_audit_employee_changes
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH ROW
    EXECUTE FUNCTION audit_employee_changes();

-- ====================
-- EVENT TRIGGER FUNCTIONS
-- ====================

-- Function for DDL event trigger
CREATE OR REPLACE FUNCTION log_ddl_changes()
RETURNS EVENT_TRIGGER 
AS $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT * FROM pg_event_trigger_ddl_commands() 
    LOOP
        INSERT INTO ddl_audit_log (
            command_tag,
            object_type,
            schema_name,
            object_name,
            command_text,
            executed_by,
            executed_at
        )
        VALUES (
            r.command_tag,
            r.object_type,
            r.schema_name,
            r.object_identity,
            current_query(),
            CURRENT_USER,
            CURRENT_TIMESTAMP
        );
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Create DDL audit table
CREATE TABLE ddl_audit_log (
    log_id SERIAL PRIMARY KEY,
    command_tag VARCHAR(50),
    object_type VARCHAR(50),
    schema_name VARCHAR(100),
    object_name VARCHAR(100),
    command_text TEXT,
    executed_by VARCHAR(100),
    executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create event trigger (requires superuser)
-- CREATE EVENT TRIGGER trg_log_ddl_changes
--     ON ddl_command_end
--     EXECUTE FUNCTION log_ddl_changes();

-- ====================
-- UTILITY FUNCTIONS
-- ====================

-- Function to generate random data
CREATE OR REPLACE FUNCTION generate_random_employee()
RETURNS TABLE (
    first_name VARCHAR,
    last_name VARCHAR,
    salary DECIMAL,
    hire_date DATE
)
AS $$
DECLARE
    first_names VARCHAR[] := ARRAY['John', 'Jane', 'Robert', 'Emily', 'Michael', 'Sarah', 'David', 'Lisa', 'James', 'Patricia'];
    last_names VARCHAR[] := ARRAY['Smith', 'Johnson', 'Williams', 'Brown', 'Jones', 'Garcia', 'Miller', 'Davis', 'Rodriguez', 'Martinez'];
BEGIN
    RETURN QUERY
    SELECT 
        first_names[floor(random() * array_length(first_names, 1) + 1)],
        last_names[floor(random() * array_length(last_names, 1) + 1)],
        (random() * 80000 + 40000)::DECIMAL(10,2),  -- Salary between 40k and 120k
        CURRENT_DATE - (random() * 365 * 5)::INTEGER  -- Hired within last 5 years
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- Test random generator
SELECT * FROM generate_random_employee();

-- Function to validate email format
CREATE OR REPLACE FUNCTION is_valid_email(email VARCHAR)
RETURNS BOOLEAN
AS $$
BEGIN
    RETURN email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$';
END;
$$ LANGUAGE plpgsql;

-- Test email validation
SELECT 
    is_valid_email('test@example.com') as valid_email,
    is_valid_email('invalid-email') as invalid_email;

-- Function to calculate age
CREATE OR REPLACE FUNCTION calculate_age(birth_date DATE)
RETURNS INTEGER
AS $$
BEGIN
    RETURN EXTRACT(YEAR FROM AGE(CURRENT_DATE, birth_date));
END;
$$ LANGUAGE plpgsql;

-- ====================
-- PERFORMANCE OPTIMIZATION
-- ====================

-- Immutable function (always returns same result for same inputs)
CREATE OR REPLACE FUNCTION calculate_tax(
    amount DECIMAL,
    tax_rate DECIMAL
)
RETURNS DECIMAL
IMMUTABLE  -- Can be optimized by query planner
AS $$
BEGIN
    RETURN amount * tax_rate;
END;
$$ LANGUAGE plpgsql;

-- Stable function (returns same result within a transaction)
CREATE OR REPLACE FUNCTION get_current_fiscal_year()
RETURNS INTEGER
STABLE  -- Same result within transaction
AS $$
BEGIN
    IF EXTRACT(MONTH FROM CURRENT_DATE) >= 7 THEN
        RETURN EXTRACT(YEAR FROM CURRENT_DATE);
    ELSE
        RETURN EXTRACT(YEAR FROM CURRENT_DATE) - 1;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Volatile function (default, can return different results each call)
CREATE OR REPLACE FUNCTION get_random_number()
RETURNS INTEGER
VOLATILE  -- Default, can change between calls
AS $$
BEGIN
    RETURN floor(random() * 100)::INTEGER;
END;
$$ LANGUAGE plpgsql;

-- Parallel safe function (can run in parallel queries)
CREATE OR REPLACE FUNCTION safe_calculation(
    a INTEGER,
    b INTEGER
)
RETURNS INTEGER
PARALLEL SAFE  -- Safe for parallel execution
AS $$
BEGIN
    RETURN a + b;
END;
$$ LANGUAGE plpgsql;

-- ====================
-- ERROR HANDLING
-- ====================

-- Function with comprehensive error handling
CREATE OR REPLACE FUNCTION safe_divide(
    numerator DECIMAL,
    denominator DECIMAL
)
RETURNS DECIMAL
AS $$
DECLARE
    result DECIMAL;
BEGIN
    -- Check for division by zero
    IF denominator = 0 THEN
        RAISE EXCEPTION 'Division by zero is not allowed';
    END IF;
    
    -- Perform calculation
    result := numerator / denominator;
    
    RETURN result;
    
EXCEPTION
    WHEN division_by_zero THEN
        RAISE NOTICE 'Caught division by zero';
        RETURN NULL;
    WHEN numeric_value_out_of_range THEN
        RAISE NOTICE 'Result out of range';
        RETURN NULL;
    WHEN OTHERS THEN
        RAISE NOTICE 'Unexpected error: %', SQLERRM;
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Test error handling
SELECT 
    safe_divide(10, 2) as normal,
    safe_divide(10, 0) as divide_by_zero,
    safe_divide(1e100, 0.0001) as potential_overflow;

-- Function with custom exceptions
CREATE OR REPLACE FUNCTION process_order(
    order_amount DECIMAL
)
RETURNS VARCHAR
AS $$
DECLARE
    min_order CONSTANT DECIMAL := 10.00;
    max_order CONSTANT DECIMAL := 10000.00;
BEGIN
    -- Validate order amount
    IF order_amount < min_order THEN
        RAISE EXCEPTION 'ORDER_TOO_SMALL' 
            USING HINT = 'Minimum order amount is $10',
                  DETAIL = 'Provided amount: $' || order_amount::TEXT;
    END IF;
    
    IF order_amount > max_order THEN
        RAISE EXCEPTION 'ORDER_TOO_LARGE'
            USING HINT = 'Maximum order amount is $10,000',
                  DETAIL = 'Provided amount: $' || order_amount::TEXT;
    END IF;
    
    -- Process order
    RETURN 'Order processed successfully';
    
EXCEPTION
    WHEN SQLSTATE 'ORDER_TOO_SMALL' THEN
        RETURN 'Error: Order amount too small';
    WHEN SQLSTATE 'ORDER_TOO_LARGE' THEN
        RETURN 'Error: Order amount too large';
END;
$$ LANGUAGE plpgsql;

-- ====================
-- FUNCTION MANAGEMENT
-- ====================

-- View all functions
SELECT 
    p.proname as function_name,
    pg_get_function_arguments(p.oid) as arguments,
    pg_get_function_result(p.oid) as return_type,
    CASE 
        WHEN p.provolatile = 'i' THEN 'IMMUTABLE'
        WHEN p.provolatile = 's' THEN 'STABLE'
        ELSE 'VOLATILE'
    END as volatility,
    CASE 
        WHEN p.proparallel = 's' THEN 'SAFE'
        WHEN p.proparallel = 'u' THEN 'UNSAFE'
        ELSE 'RESTRICTED'
    END as parallel_safe,
    l.lanname as language
FROM pg_proc p
JOIN pg_language l ON p.prolang = l.oid
WHERE p.pronamespace = 'public'::regnamespace
ORDER BY p.proname;

-- Get function definition
SELECT pg_get_functiondef(oid)
FROM pg_proc
WHERE proname = 'get_full_name'
AND pronamespace = 'public'::regnamespace;

-- Check function dependencies
SELECT 
    dependent_ns.nspname as dependent_schema,
    dependent_proc.proname as dependent_function,
    dependency_ns.nspname as dependency_schema,
    dependency_obj.relname as dependency_table
FROM pg_depend
JOIN pg_proc dependent_proc ON pg_depend.objid = dependent_proc.oid
JOIN pg_namespace dependent_ns ON dependent_proc.pronamespace = dependent_ns.oid
JOIN pg_class dependency_obj ON pg_depend.refobjid = dependency_obj.oid
JOIN pg_namespace dependency_ns ON dependency_obj.relnamespace = dependency_ns.oid
WHERE dependent_proc.proname = 'get_employees_by_dept';

-- ====================
-- PRACTICAL EXAMPLES
-- ====================

-- Complete example: Employee management system
CREATE OR REPLACE FUNCTION promote_employee(
    emp_id INTEGER,
    new_salary DECIMAL,
    new_title VARCHAR DEFAULT NULL
)
RETURNS TABLE (
    success BOOLEAN,
    message VARCHAR,
    old_salary DECIMAL,
    new_salary DECIMAL,
    salary_increase DECIMAL
)
AS $$
DECLARE
    current_salary DECIMAL;
    emp_record RECORD;
BEGIN
    -- Get current employee data
    SELECT * INTO emp_record
    FROM employees
    WHERE emp_id = promote_employee.emp_id;
    
    IF NOT FOUND THEN
        success := FALSE;
        message := 'Employee not found';
        RETURN NEXT;
        RETURN;
    END IF;
    
    -- Store current salary
    current_salary := emp_record.salary;
    
    -- Validate salary increase (max 20% increase)
    IF new_salary > current_salary * 1.2 THEN
        success := FALSE;
        message := 'Salary increase exceeds 20% limit';
        old_salary := current_salary;
        new_salary := new_salary;
        salary_increase := new_salary - current_salary;
        RETURN NEXT;
        RETURN;
    END IF;
    
    -- Update employee
    UPDATE employees
    SET 
        salary = new_salary,
        updated_at = CURRENT_TIMESTAMP
    WHERE emp_id = promote_employee.emp_id;
    
    -- Log the promotion
    INSERT INTO promotion_history (
        emp_id,
        old_salary,
        new_salary,
        promotion_date,
        promoted_by
    )
    VALUES (
        emp_id,
        current_salary,
        new_salary,
        CURRENT_DATE,
        CURRENT_USER
    );
    
    -- Return success
    success := TRUE;
    message := 'Employee promoted successfully';
    old_salary := current_salary;
    new_salary := new_salary;
    salary_increase := new_salary - current_salary;
    
    RETURN NEXT;
END;
$$ LANGUAGE plpgsql;

-- Create promotion history table
CREATE TABLE promotion_history (
    promotion_id SERIAL PRIMARY KEY,
    emp_id INTEGER REFERENCES employees(emp_id),
    old_salary DECIMAL(10,2),
    new_salary DECIMAL(10,2),
    salary_increase DECIMAL(10,2) GENERATED ALWAYS AS (new_salary - old_salary) STORED,
    promotion_date DATE DEFAULT CURRENT_DATE,
    promoted_by VARCHAR(100) DEFAULT CURRENT_USER
);

-- Test promotion function
SELECT * FROM promote_employee(1, 85000.00);

-- View promotion history
SELECT * FROM promotion_history;

-- ====================
-- CLEANUP
-- ====================

-- Drop functions (in dependency order)
DROP FUNCTION IF EXISTS promote_employee(INTEGER, DECIMAL, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS safe_divide(DECIMAL, DECIMAL) CASCADE;
DROP FUNCTION IF EXISTS process_order(DECIMAL) CASCADE;
DROP FUNCTION IF EXISTS calculate_tax(DECIMAL, DECIMAL) CASCADE;
DROP FUNCTION IF EXISTS get_current_fiscal_year() CASCADE;
DROP FUNCTION IF EXISTS get_random_number() CASCADE;
DROP FUNCTION IF EXISTS safe_calculation(INTEGER, INTEGER) CASCADE;
DROP FUNCTION IF EXISTS is_valid_email(VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS calculate_age(DATE) CASCADE;
DROP FUNCTION IF EXISTS generate_random_employee() CASCADE;
DROP FUNCTION IF EXISTS log_ddl_changes() CASCADE;
DROP FUNCTION IF EXISTS audit_employee_changes() CASCADE;
DROP FUNCTION IF EXISTS set_updated_timestamp() CASCADE;
DROP FUNCTION IF EXISTS set_created_timestamp() CASCADE;
DROP FUNCTION IF EXISTS fibonacci_memo(INTEGER, INTEGER[]) CASCADE;
DROP FUNCTION IF EXISTS fibonacci(INTEGER) CASCADE;
DROP FUNCTION IF EXISTS factorial(INTEGER) CASCADE;
DROP FUNCTION IF EXISTS get_public_employee_data(INTEGER) CASCADE;
DROP FUNCTION IF EXISTS get_employee_sensitive_data(INTEGER) CASCADE;
DROP FUNCTION IF EXISTS array_contains(ANYARRAY, ANYELEMENT) CASCADE;
DROP FUNCTION IF EXISTS get_max_value(ANYELEMENT, ANYELEMENT) CASCADE;
DROP FUNCTION IF EXISTS calculate_bonus(DECIMAL, INTEGER, BOOLEAN) CASCADE;
DROP FUNCTION IF EXISTS calculate_bonus(DECIMAL, INTEGER) CASCADE;
DROP FUNCTION IF EXISTS transfer_employee(INTEGER, INTEGER, BOOLEAN, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS update_employee_salary(INTEGER, DECIMAL, VARCHAR) CASCADE;
DROP AGGREGATE IF EXISTS running_total(NUMERIC) CASCADE;
DROP FUNCTION IF EXISTS running_total_state(NUMERIC, NUMERIC) CASCADE;
DROP AGGREGATE IF EXISTS weighted_avg(NUMERIC, NUMERIC) CASCADE;
DROP FUNCTION IF EXISTS weighted_avg_final(NUMERIC[]) CASCADE;
DROP FUNCTION IF EXISTS weighted_avg_state(NUMERIC[], NUMERIC, NUMERIC) CASCADE;
DROP FUNCTION IF EXISTS search_employees(VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS get_employees_by_dept(INTEGER) CASCADE;
DROP FUNCTION IF EXISTS get_employee_stats() CASCADE;
DROP FUNCTION IF EXISTS calculate_discount(DECIMAL, DECIMAL, DECIMAL) CASCADE;
DROP FUNCTION IF EXISTS get_full_name(VARCHAR, VARCHAR) CASCADE;

-- Drop tables
DROP TABLE IF EXISTS ddl_audit_log CASCADE;
DROP TABLE IF EXISTS employee_audit CASCADE;
DROP TABLE IF EXISTS promotion_history CASCADE;
DROP TABLE IF EXISTS employee_transfers CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP TABLE IF EXISTS employees CASCADE;

-- Note: Database drop should be done separately
-- DROP DATABASE functions_demo;