-- ============================================
-- 5. DQL - SELECT QUERIES
-- ============================================

-- Create sample database
CREATE DATABASE dql_demo;
\c dql_demo

-- Create sample tables with data
CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    location VARCHAR(100),
    budget DECIMAL(15,2)
);

CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    hire_date DATE NOT NULL,
    salary DECIMAL(10,2),
    commission_pct DECIMAL(5,2),
    manager_id INTEGER REFERENCES employees(employee_id),
    department_id INTEGER REFERENCES departments(department_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE projects (
    project_id SERIAL PRIMARY KEY,
    project_name VARCHAR(100) NOT NULL,
    department_id INTEGER REFERENCES departments(department_id),
    start_date DATE,
    end_date DATE,
    budget DECIMAL(15,2),
    status VARCHAR(20)
);

CREATE TABLE employee_projects (
    employee_id INTEGER REFERENCES employees(employee_id) ON DELETE CASCADE,
    project_id INTEGER REFERENCES projects(project_id) ON DELETE CASCADE,
    role VARCHAR(50),
    hours_assigned INTEGER DEFAULT 0,
    joined_date DATE DEFAULT CURRENT_DATE,
    PRIMARY KEY (employee_id, project_id)
);

CREATE TABLE job_history (
    history_id SERIAL PRIMARY KEY,
    employee_id INTEGER REFERENCES employees(employee_id),
    department_id INTEGER REFERENCES departments(department_id),
    job_title VARCHAR(100),
    start_date DATE,
    end_date DATE
);

-- Insert sample data
INSERT INTO departments (department_name, location, budget) VALUES
('Engineering', 'New York', 1000000.00),
('Sales', 'Chicago', 800000.00),
('Marketing', 'Los Angeles', 600000.00),
('Human Resources', 'Boston', 400000.00),
('Finance', 'San Francisco', 900000.00),
('IT', 'Seattle', 700000.00),
('Operations', 'Austin', 500000.00);

INSERT INTO employees (first_name, last_name, email, phone, hire_date, salary, commission_pct, manager_id, department_id) VALUES
('John', 'Doe', 'john.doe@company.com', '+1-555-0101', '2018-06-15', 75000.00, NULL, NULL, 1),
('Jane', 'Smith', 'jane.smith@company.com', '+1-555-0102', '2019-03-22', 68000.00, 5.00, 1, 2),
('Robert', 'Johnson', 'robert.johnson@company.com', '+1-555-0103', '2020-11-10', 62000.00, NULL, 1, 1),
('Emily', 'Williams', 'emily.williams@company.com', '+1-555-0104', '2017-08-30', 82000.00, 7.50, NULL, 3),
('Michael', 'Brown', 'michael.brown@company.com', '+1-555-0105', '2021-01-15', 58000.00, NULL, 1, 1),
('Sarah', 'Davis', 'sarah.davis@company.com', '+1-555-0106', '2016-05-20', 95000.00, 10.00, 4, 4),
('David', 'Miller', 'david.miller@company.com', '+1-555-0107', '2019-09-05', 72000.00, 4.00, 4, 2),
('Lisa', 'Wilson', 'lisa.wilson@company.com', '+1-555-0108', '2020-07-12', 65000.00, NULL, 1, 5),
('James', 'Taylor', 'james.taylor@company.com', '+1-555-0109', '2018-12-01', 78000.00, 6.00, 4, 3),
('Patricia', 'Anderson', 'patricia.anderson@company.com', '+1-555-0110', '2021-04-18', 54000.00, NULL, 1, 1);

-- Update manager relationships
UPDATE employees SET manager_id = 1 WHERE employee_id IN (2, 3, 5, 8, 10);
UPDATE employees SET manager_id = 4 WHERE employee_id IN (6, 7, 9);

INSERT INTO projects (project_name, department_id, start_date, end_date, budget, status) VALUES
('Website Redesign', 1, '2023-01-15', '2023-06-30', 50000.00, 'completed'),
('Sales Campaign Q1', 2, '2023-01-01', '2023-03-31', 30000.00, 'completed'),
('Product Launch', 3, '2023-02-01', '2023-12-31', 100000.00, 'in progress'),
('HR System Upgrade', 4, '2023-03-01', '2023-08-31', 75000.00, 'in progress'),
('Financial Audit', 5, '2023-01-10', '2023-02-28', 25000.00, 'completed'),
('Infrastructure Migration', 6, '2023-04-01', '2023-09-30', 150000.00, 'in progress'),
('Mobile App Development', 1, '2023-05-01', '2023-11-30', 120000.00, 'planned');

INSERT INTO employee_projects (employee_id, project_id, role, hours_assigned, joined_date) VALUES
(1, 1, 'Project Manager', 200, '2023-01-15'),
(3, 1, 'Frontend Developer', 180, '2023-01-20'),
(5, 1, 'Backend Developer', 160, '2023-01-20'),
(2, 2, 'Sales Lead', 120, '2023-01-01'),
(7, 2, 'Sales Representative', 100, '2023-01-05'),
(4, 3, 'Marketing Lead', 220, '2023-02-01'),
(9, 3, 'Content Specialist', 150, '2023-02-05'),
(6, 4, 'HR Manager', 180, '2023-03-01'),
(8, 5, 'Financial Analyst', 90, '2023-01-10'),
(1, 7, 'Technical Lead', 100, '2023-05-01'),
(3, 7, 'Mobile Developer', 140, '2023-05-01');

INSERT INTO job_history (employee_id, department_id, job_title, start_date, end_date) VALUES
(1, 1, 'Software Engineer', '2018-06-15', '2020-12-31'),
(1, 1, 'Senior Software Engineer', '2021-01-01', NULL),
(2, 2, 'Sales Associate', '2019-03-22', '2021-06-30'),
(2, 2, 'Sales Manager', '2021-07-01', NULL),
(4, 3, 'Marketing Specialist', '2017-08-30', '2020-05-31'),
(4, 3, 'Marketing Manager', '2020-06-01', NULL);

-- ====================
-- BASIC SELECT QUERIES
-- ====================

-- Select all columns
SELECT * FROM employees;

-- Select specific columns
SELECT first_name, last_name, salary FROM employees;

-- Select with column aliases
SELECT 
    first_name AS "First Name",
    last_name AS "Last Name",
    salary AS "Annual Salary"
FROM employees;

-- Select with table alias
SELECT e.first_name, e.last_name, d.department_name
FROM employees e
JOIN departments d ON e.department_id = d.department_id;

-- Select distinct values
SELECT DISTINCT department_id FROM employees;

-- Select with expressions
SELECT 
    first_name,
    last_name,
    salary,
    salary * 1.10 AS "Salary with 10% raise",
    salary / 12 AS "Monthly Salary"
FROM employees;

-- Select with string concatenation
SELECT 
    first_name || ' ' || last_name AS full_name,
    email
FROM employees;

-- ====================
-- WHERE CLAUSE
-- ====================

-- Equality
SELECT * FROM employees WHERE department_id = 1;

-- Inequality
SELECT * FROM employees WHERE salary > 70000;

-- Multiple conditions (AND)
SELECT * FROM employees 
WHERE department_id = 1 AND salary > 60000;

-- Multiple conditions (OR)
SELECT * FROM employees 
WHERE department_id = 1 OR department_id = 2;

-- BETWEEN
SELECT * FROM employees 
WHERE salary BETWEEN 60000 AND 80000;

-- IN
SELECT * FROM employees 
WHERE department_id IN (1, 2, 3);

-- NOT IN
SELECT * FROM employees 
WHERE department_id NOT IN (4, 5);

-- LIKE (pattern matching)
SELECT * FROM employees 
WHERE email LIKE '%@company.com';

SELECT * FROM employees 
WHERE first_name LIKE 'J%';  -- Starts with J

SELECT * FROM employees 
WHERE last_name LIKE '%son';  -- Ends with son

SELECT * FROM employees 
WHERE first_name LIKE '_ohn';  -- 4 letters, starts with any, then 'ohn'

-- ILIKE (case-insensitive LIKE)
SELECT * FROM employees 
WHERE first_name ILIKE 'j%';  -- Starts with j or J

-- IS NULL
SELECT * FROM employees 
WHERE manager_id IS NULL;

-- IS NOT NULL
SELECT * FROM employees 
WHERE commission_pct IS NOT NULL;

-- ====================
-- ORDER BY
-- ====================

-- Single column sort
SELECT * FROM employees ORDER BY salary DESC;

-- Multiple column sort
SELECT * FROM employees 
ORDER BY department_id ASC, salary DESC;

-- Sort by column number
SELECT first_name, last_name, salary 
FROM employees 
ORDER BY 3 DESC;  -- Sort by 3rd column (salary)

-- Sort with NULLS FIRST/LAST
SELECT * FROM employees 
ORDER BY commission_pct DESC NULLS LAST;

-- ====================
-- LIMIT and OFFSET
-- ====================

-- Top N rows
SELECT * FROM employees ORDER BY salary DESC LIMIT 5;

-- Pagination
SELECT * FROM employees 
ORDER BY employee_id 
LIMIT 5 OFFSET 0;  -- Page 1

SELECT * FROM employees 
ORDER BY employee_id 
LIMIT 5 OFFSET 5;  -- Page 2

-- FETCH FIRST (standard SQL)
SELECT * FROM employees 
ORDER BY salary DESC 
FETCH FIRST 3 ROWS ONLY;

-- FETCH with ties
SELECT * FROM employees 
ORDER BY salary DESC 
FETCH FIRST 3 ROWS WITH TIES;

-- ====================
-- AGGREGATE FUNCTIONS
-- ====================

-- COUNT
SELECT COUNT(*) AS total_employees FROM employees;

SELECT COUNT(DISTINCT department_id) AS unique_departments FROM employees;

-- SUM
SELECT SUM(salary) AS total_salary_expense FROM employees;

SELECT department_id, SUM(salary) AS dept_total_salary
FROM employees 
GROUP BY department_id;

-- AVG
SELECT AVG(salary) AS average_salary FROM employees;

-- MIN and MAX
SELECT 
    MIN(salary) AS min_salary,
    MAX(salary) AS max_salary,
    MAX(salary) - MIN(salary) AS salary_range
FROM employees;

-- Standard deviation and variance
SELECT 
    STDDEV(salary) AS salary_stddev,
    VARIANCE(salary) AS salary_variance
FROM employees;

-- ====================
-- GROUP BY
-- ====================

-- Group by single column
SELECT 
    department_id,
    COUNT(*) AS employee_count,
    AVG(salary) AS avg_salary
FROM employees
GROUP BY department_id
ORDER BY avg_salary DESC;

-- Group by multiple columns
SELECT 
    department_id,
    EXTRACT(YEAR FROM hire_date) AS hire_year,
    COUNT(*) AS hired_count,
    AVG(salary) AS avg_salary
FROM employees
GROUP BY department_id, EXTRACT(YEAR FROM hire_date)
ORDER BY department_id, hire_year;

-- Group with HAVING clause
SELECT 
    department_id,
    COUNT(*) AS employee_count,
    AVG(salary) AS avg_salary
FROM employees
GROUP BY department_id
HAVING AVG(salary) > 65000
ORDER BY avg_salary DESC;

-- ====================
-- JOINS
-- ====================

-- INNER JOIN
SELECT 
    e.first_name,
    e.last_name,
    d.department_name,
    e.salary
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id;

-- LEFT JOIN
SELECT 
    e.first_name,
    e.last_name,
    d.department_name
FROM employees e
LEFT JOIN departments d ON e.department_id = d.department_id;

-- RIGHT JOIN
SELECT 
    d.department_name,
    e.first_name,
    e.last_name
FROM departments d
RIGHT JOIN employees e ON d.department_id = e.department_id;

-- FULL OUTER JOIN
SELECT 
    e.first_name,
    e.last_name,
    d.department_name
FROM employees e
FULL OUTER JOIN departments d ON e.department_id = d.department_id;

-- CROSS JOIN
SELECT 
    e.first_name,
    d.department_name
FROM employees e
CROSS JOIN departments d
LIMIT 10;

-- SELF JOIN
SELECT 
    e1.first_name || ' ' || e1.last_name AS employee,
    e2.first_name || ' ' || e2.last_name AS manager
FROM employees e1
LEFT JOIN employees e2 ON e1.manager_id = e2.employee_id;

-- NATURAL JOIN (joins on columns with same name)
SELECT *
FROM employees
NATURAL JOIN departments;

-- ====================
-- SET OPERATIONS
-- ====================

-- UNION (removes duplicates)
SELECT department_id FROM employees
WHERE salary > 70000
UNION
SELECT department_id FROM departments
WHERE budget > 750000;

-- UNION ALL (keeps duplicates)
SELECT department_id FROM employees
WHERE salary > 70000
UNION ALL
SELECT department_id FROM departments
WHERE budget > 750000;

-- INTERSECT
SELECT department_id FROM employees
WHERE salary > 70000
INTERSECT
SELECT department_id FROM departments
WHERE location = 'New York';

-- EXCEPT (MINUS in other databases)
SELECT department_id FROM departments
EXCEPT
SELECT department_id FROM employees
WHERE salary > 70000;

-- ====================
-- SUBQUERIES
-- ====================

-- Scalar subquery (returns single value)
SELECT 
    first_name,
    last_name,
    salary,
    (SELECT AVG(salary) FROM employees) AS company_avg_salary,
    salary - (SELECT AVG(salary) FROM employees) AS diff_from_avg
FROM employees;

-- Row subquery
SELECT *
FROM employees
WHERE (department_id, salary) IN (
    SELECT department_id, MAX(salary)
    FROM employees
    GROUP BY department_id
);

-- Column subquery
SELECT 
    d.department_name,
    (SELECT COUNT(*) FROM employees e WHERE e.department_id = d.department_id) AS emp_count
FROM departments d;

-- Table subquery (derived table)
SELECT 
    dept_stats.department_name,
    dept_stats.avg_salary
FROM (
    SELECT 
        d.department_name,
        AVG(e.salary) AS avg_salary
    FROM departments d
    JOIN employees e ON d.department_id = e.department_id
    GROUP BY d.department_name
) AS dept_stats
WHERE dept_stats.avg_salary > 70000;

-- Correlated subquery
SELECT 
    e1.first_name,
    e1.last_name,
    e1.salary,
    e1.department_id
FROM employees e1
WHERE e1.salary > (
    SELECT AVG(e2.salary)
    FROM employees e2
    WHERE e2.department_id = e1.department_id
);

-- EXISTS
SELECT 
    d.department_name
FROM departments d
WHERE EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.department_id = d.department_id
    AND e.salary > 80000
);

-- NOT EXISTS
SELECT 
    d.department_name
FROM departments d
WHERE NOT EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.department_id = d.department_id
);

-- ====================
-- COMMON TABLE EXPRESSIONS (CTEs)
-- ====================

-- Simple CTE
WITH high_earners AS (
    SELECT *
    FROM employees
    WHERE salary > 75000
)
SELECT * FROM high_earners ORDER BY salary DESC;

-- Multiple CTEs
WITH 
dept_summary AS (
    SELECT 
        department_id,
        COUNT(*) AS emp_count,
        AVG(salary) AS avg_salary
    FROM employees
    GROUP BY department_id
),
high_budget_depts AS (
    SELECT department_id
    FROM departments
    WHERE budget > 700000
)
SELECT 
    d.department_name,
    ds.emp_count,
    ds.avg_salary,
    d.budget
FROM dept_summary ds
JOIN departments d ON ds.department_id = d.department_id
JOIN high_budget_depts hbd ON d.department_id = hbd.department_id
ORDER BY ds.avg_salary DESC;

-- Recursive CTE
WITH RECURSIVE employee_hierarchy AS (
    -- Anchor member
    SELECT 
        employee_id,
        first_name,
        last_name,
        manager_id,
        1 AS level,
        ARRAY[employee_id] AS path
    FROM employees
    WHERE manager_id IS NULL
    
    UNION ALL
    
    -- Recursive member
    SELECT 
        e.employee_id,
        e.first_name,
        e.last_name,
        e.manager_id,
        eh.level + 1,
        eh.path || e.employee_id
    FROM employees e
    JOIN employee_hierarchy eh ON e.manager_id = eh.employee_id
)
SELECT 
    employee_id,
    first_name,
    last_name,
    level,
    path
FROM employee_hierarchy
ORDER BY path;

-- ====================
-- WINDOW FUNCTIONS
-- ====================

-- ROW_NUMBER
SELECT 
    first_name,
    last_name,
    salary,
    department_id,
    ROW_NUMBER() OVER (ORDER BY salary DESC) AS salary_rank,
    ROW_NUMBER() OVER (PARTITION BY department_id ORDER BY salary DESC) AS dept_salary_rank
FROM employees;

-- RANK and DENSE_RANK
SELECT 
    first_name,
    last_name,
    salary,
    department_id,
    RANK() OVER (ORDER BY salary DESC) AS rank_with_gaps,
    DENSE_RANK() OVER (ORDER BY salary DESC) AS dense_rank_no_gaps
FROM employees;

-- NTILE (divide into buckets)
SELECT 
    first_name,
    last_name,
    salary,
    NTILE(4) OVER (ORDER BY salary DESC) AS salary_quartile
FROM employees;

-- Aggregate window functions
SELECT 
    first_name,
    last_name,
    salary,
    department_id,
    AVG(salary) OVER (PARTITION BY department_id) AS dept_avg_salary,
    salary - AVG(salary) OVER (PARTITION BY department_id) AS diff_from_dept_avg,
    SUM(salary) OVER (PARTITION BY department_id) AS dept_total_salary,
    salary / SUM(salary) OVER (PARTITION BY department_id) * 100 AS salary_percent_of_dept
FROM employees;

-- LAG and LEAD (access previous/next rows)
SELECT 
    first_name,
    last_name,
    hire_date,
    salary,
    LAG(salary, 1) OVER (ORDER BY hire_date) AS prev_salary,
    LEAD(salary, 1) OVER (ORDER BY hire_date) AS next_salary,
    salary - LAG(salary, 1) OVER (ORDER BY hire_date) AS salary_change
FROM employees
ORDER BY hire_date;

-- FIRST_VALUE and LAST_VALUE
SELECT 
    first_name,
    last_name,
    salary,
    department_id,
    FIRST_VALUE(salary) OVER (PARTITION BY department_id ORDER BY salary DESC) AS highest_in_dept,
    LAST_VALUE(salary) OVER (PARTITION BY department_id ORDER BY salary DESC ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS lowest_in_dept
FROM employees;

-- ====================
-- PIVOT TABLES (CROSSTAB)
-- ====================

-- Enable tablefunc extension
CREATE EXTENSION IF NOT EXISTS tablefunc;

-- Create pivot table
SELECT * FROM crosstab(
    $$
    SELECT 
        d.department_name,
        EXTRACT(YEAR FROM e.hire_date)::TEXT as hire_year,
        COUNT(*) as hired_count
    FROM employees e
    JOIN departments d ON e.department_id = d.department_id
    WHERE EXTRACT(YEAR FROM e.hire_date) BETWEEN 2018 AND 2021
    GROUP BY d.department_name, EXTRACT(YEAR FROM e.hire_date)
    ORDER BY 1, 2
    $$,
    $$
    SELECT DISTINCT EXTRACT(YEAR FROM hire_date)::TEXT
    FROM employees
    WHERE EXTRACT(YEAR FROM hire_date) BETWEEN 2018 AND 2021
    ORDER BY 1
    $$
) AS ct(department_name TEXT, "2018" INT, "2019" INT, "2020" INT, "2021" INT);

-- ====================
-- FULL TEXT SEARCH
-- ====================

-- Create a table with text search
CREATE TABLE documents (
    doc_id SERIAL PRIMARY KEY,
    title VARCHAR(200),
    content TEXT,
    tsv TSVECTOR GENERATED ALWAYS AS (to_tsvector('english', title || ' ' || content)) STORED
);

-- Create index for text search
CREATE INDEX idx_documents_tsv ON documents USING GIN(tsv);

-- Insert sample documents
INSERT INTO documents (title, content) VALUES
('PostgreSQL Guide', 'PostgreSQL is a powerful open source object-relational database system.'),
('SQL Best Practices', 'Learn the best practices for writing efficient SQL queries.'),
('Database Performance', 'How to optimize your database for maximum performance.'),
('Data Modeling', 'Understanding data modeling concepts and techniques.'),
('Advanced SQL Queries', 'Master advanced SQL query techniques and window functions.');

-- Simple text search
SELECT * FROM documents 
WHERE content ILIKE '%database%';

-- Full text search
SELECT 
    title,
    content,
    ts_rank(tsv, query) AS rank
FROM documents, to_tsquery('english', 'database & performance') query
WHERE tsv @@ query
ORDER BY rank DESC;

-- Full text search with highlighting
SELECT 
    title,
    ts_headline('english', content, query) AS highlighted_content
FROM documents, to_tsquery('english', 'SQL') query
WHERE tsv @@ query;

-- ====================
-- JSON QUERIES
-- ====================

-- Create table with JSONB
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    attributes JSONB,
    price DECIMAL(10,2)
);

-- Insert JSON data
INSERT INTO products (product_name, attributes, price) VALUES
('Laptop', '{"brand": "Dell", "specs": {"ram": "16GB", "storage": "512GB SSD", "processor": "i7"}, "colors": ["black", "silver"]}', 1299.99),
('Smartphone', '{"brand": "Apple", "specs": {"storage": "256GB", "camera": "12MP"}, "colors": ["space gray", "silver", "gold"]}', 999.99),
('Tablet', '{"brand": "Samsung", "specs": {"screen": "10.5 inch", "storage": "128GB"}, "colors": ["black", "white"]}', 499.99);

-- Query JSON data
SELECT 
    product_name,
    attributes->>'brand' AS brand,
    attributes->'specs'->>'storage' AS storage,
    attributes->'colors'->>0 AS primary_color,
    price
FROM products;

-- Search in JSON
SELECT product_name, price
FROM products
WHERE attributes @> '{"brand": "Apple"}';

SELECT product_name, price
FROM products
WHERE attributes->'specs'->>'storage' = '512GB SSD';

-- JSON functions
SELECT 
    product_name,
    jsonb_pretty(attributes) AS pretty_json,
    jsonb_array_length(attributes->'colors') AS color_count,
    jsonb_object_keys(attributes->'specs') AS spec_keys
FROM products;

-- ====================
-- ARRAY QUERIES
-- ====================

-- Create table with arrays
CREATE TABLE courses (
    course_id SERIAL PRIMARY KEY,
    course_name VARCHAR(100),
    tags TEXT[],
    prerequisites INTEGER[]  -- references to other course_ids
);

INSERT INTO courses (course_name, tags, prerequisites) VALUES
('Introduction to SQL', '{"database", "sql", "beginner"}', '{}'),
('Advanced PostgreSQL', '{"database", "postgresql", "advanced"}', '{1}'),
('Data Science with Python', '{"python", "data-science", "machine-learning"}', '{}'),
('Database Design', '{"database", "design", "intermediate"}', '{1}'),
('Big Data Analytics', '{"big-data", "analytics", "advanced"}', '{3,4}');

-- Query arrays
SELECT * FROM courses WHERE 'database' = ANY(tags);

SELECT * FROM courses WHERE tags @> '{"advanced"}';

SELECT * FROM courses WHERE tags && '{"python", "sql"}';

-- Unnest arrays
SELECT 
    course_name,
    unnest(tags) AS tag
FROM courses
ORDER BY course_name, tag;

-- Array functions
SELECT 
    course_name,
    array_length(tags, 1) AS tag_count,
    array_to_string(tags, ', ') AS tags_string,
    prerequisites,
    array_position(prerequisites, 1) AS has_sql_prereq
FROM courses;

-- ====================
-- CASE EXPRESSIONS
-- ====================

-- Simple CASE
SELECT 
    first_name,
    last_name,
    salary,
    CASE 
        WHEN salary < 60000 THEN 'Junior'
        WHEN salary BETWEEN 60000 AND 80000 THEN 'Mid-Level'
        WHEN salary > 80000 THEN 'Senior'
        ELSE 'Other'
    END AS level
FROM employees;

-- Searched CASE in SELECT
SELECT 
    department_name,
    budget,
    CASE 
        WHEN budget > 800000 THEN 'High Budget'
        WHEN budget BETWEEN 500000 AND 800000 THEN 'Medium Budget'
        ELSE 'Low Budget'
    END AS budget_category
FROM departments;

-- CASE in ORDER BY
SELECT 
    first_name,
    last_name,
    salary,
    department_id
FROM employees
ORDER BY 
    CASE 
        WHEN department_id = 1 THEN 1
        WHEN department_id = 2 THEN 2
        ELSE 3
    END,
    salary DESC;

-- CASE in GROUP BY
SELECT 
    CASE 
        WHEN salary < 60000 THEN 'Under 60k'
        WHEN salary BETWEEN 60000 AND 80000 THEN '60k-80k'
        ELSE 'Over 80k'
    END AS salary_range,
    COUNT(*) AS employee_count,
    AVG(salary) AS avg_salary_in_range
FROM employees
GROUP BY 
    CASE 
        WHEN salary < 60000 THEN 'Under 60k'
        WHEN salary BETWEEN 60000 AND 80000 THEN '60k-80k'
        ELSE 'Over 80k'
    END
ORDER BY avg_salary_in_range DESC;

-- ====================
-- DATE/TIME FUNCTIONS
-- ====================

-- Current date/time
SELECT 
    CURRENT_DATE AS today,
    CURRENT_TIME AS current_time,
    CURRENT_TIMESTAMP AS now,
    LOCALTIMESTAMP AS local_now;

-- Date arithmetic
SELECT 
    hire_date,
    CURRENT_DATE - hire_date AS days_since_hire,
    AGE(CURRENT_DATE, hire_date) AS employment_duration,
    hire_date + INTERVAL '1 year' AS first_anniversary,
    hire_date + (INTERVAL '1 month' * 6) AS six_months_later
FROM employees;

-- Date extraction
SELECT 
    hire_date,
    EXTRACT(YEAR FROM hire_date) AS hire_year,
    EXTRACT(MONTH FROM hire_date) AS hire_month,
    EXTRACT(DAY FROM hire_date) AS hire_day,
    EXTRACT(DOW FROM hire_date) AS day_of_week,  -- 0=Sunday, 6=Saturday
    EXTRACT(QUARTER FROM hire_date) AS hire_quarter
FROM employees;

-- Date formatting
SELECT 
    hire_date,
    TO_CHAR(hire_date, 'DD-Mon-YYYY') AS formatted_date,
    TO_CHAR(hire_date, 'Day, Month DD, YYYY') AS long_date,
    TO_CHAR(hire_date, 'YYYY-MM') AS year_month
FROM employees;

-- ====================
-- ADVANCED PATTERNS
-- ====================

-- Gaps and islands problem
WITH salary_changes AS (
    SELECT 
        employee_id,
        hire_date,
        salary,
        LAG(salary) OVER (ORDER BY hire_date) AS prev_salary,
        CASE 
            WHEN salary = LAG(salary) OVER (ORDER BY hire_date) THEN 0
            ELSE 1
        END AS change_flag
    FROM employees
    ORDER BY hire_date
),
salary_groups AS (
    SELECT 
        *,
        SUM(change_flag) OVER (ORDER BY hire_date) AS salary_group
    FROM salary_changes
)
SELECT 
    MIN(hire_date) AS period_start,
    MAX(hire_date) AS period_end,
    salary,
    COUNT(*) AS employees_in_period
FROM salary_groups
GROUP BY salary_group, salary
ORDER BY period_start;

-- Running total
SELECT 
    hire_date,
    first_name,
    last_name,
    salary,
    SUM(salary) OVER (ORDER BY hire_date) AS running_total,
    COUNT(*) OVER (ORDER BY hire_date) AS running_count
FROM employees
ORDER BY hire_date;

-- Moving average
SELECT 
    hire_date,
    first_name,
    last_name,
    salary,
    AVG(salary) OVER (ORDER BY hire_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moving_avg_3
FROM employees
ORDER BY hire_date;

-- ====================
-- QUERY OPTIMIZATION TIPS
-- ====================

-- 1. Use EXPLAIN to analyze query plans
EXPLAIN SELECT * FROM employees WHERE department_id = 1;

-- 2. Use EXPLAIN ANALYZE for actual execution times
EXPLAIN ANALYZE SELECT * FROM employees WHERE department_id = 1;

-- 3. Create indexes for frequently queried columns
CREATE INDEX idx_employees_department_id ON employees(department_id);
CREATE INDEX idx_employees_salary ON employees(salary);
CREATE INDEX idx_employees_name ON employees(last_name, first_name);

-- 4. Use covering indexes
CREATE INDEX idx_covering_employee_info ON employees(department_id, salary) INCLUDE (first_name, last_name);

-- 5. Avoid SELECT * when possible
-- Bad: SELECT * FROM employees;
-- Good: SELECT first_name, last_name, salary FROM employees;

-- 6. Use EXISTS instead of IN for subqueries
-- When checking for existence, EXISTS is usually faster

-- ====================
-- CLEANUP
-- ====================

-- Drop all objects
DROP TABLE IF EXISTS documents CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS courses CASCADE;
DROP TABLE IF EXISTS job_history CASCADE;
DROP TABLE IF EXISTS employee_projects CASCADE;
DROP TABLE IF EXISTS projects CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP EXTENSION IF EXISTS tablefunc;

-- Note: Database drop should be done separately
-- DROP DATABASE dql_demo;