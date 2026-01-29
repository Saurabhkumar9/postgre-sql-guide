-- ============================================
-- 6. JOINS & SUBQUERIES
-- ============================================

-- Create sample database
CREATE DATABASE joins_demo;
\c joins_demo

-- Create comprehensive sample tables
CREATE TABLE departments (
    dept_id SERIAL PRIMARY KEY,
    dept_name VARCHAR(50) NOT NULL,
    location VARCHAR(50),
    budget DECIMAL(12,2)
);

CREATE TABLE employees (
    emp_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    hire_date DATE NOT NULL,
    salary DECIMAL(10,2),
    commission_pct DECIMAL(5,2),
    manager_id INTEGER,
    dept_id INTEGER,
    CONSTRAINT fk_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id),
    CONSTRAINT fk_manager FOREIGN KEY (manager_id) REFERENCES employees(emp_id)
);

CREATE TABLE projects (
    project_id SERIAL PRIMARY KEY,
    project_name VARCHAR(100) NOT NULL,
    dept_id INTEGER REFERENCES departments(dept_id),
    start_date DATE,
    end_date DATE,
    budget DECIMAL(12,2),
    status VARCHAR(20)
);

CREATE TABLE project_assignments (
    emp_id INTEGER REFERENCES employees(emp_id),
    project_id INTEGER REFERENCES projects(project_id),
    role VARCHAR(50),
    hours_assigned INTEGER,
    start_date DATE,
    end_date DATE,
    PRIMARY KEY (emp_id, project_id)
);

CREATE TABLE job_history (
    history_id SERIAL PRIMARY KEY,
    emp_id INTEGER REFERENCES employees(emp_id),
    dept_id INTEGER REFERENCES departments(dept_id),
    job_title VARCHAR(100),
    start_date DATE,
    end_date DATE
);

CREATE TABLE skills (
    skill_id SERIAL PRIMARY KEY,
    skill_name VARCHAR(50) UNIQUE NOT NULL,
    category VARCHAR(50)
);

CREATE TABLE employee_skills (
    emp_id INTEGER REFERENCES employees(emp_id),
    skill_id INTEGER REFERENCES skills(skill_id),
    proficiency_level INTEGER CHECK (proficiency_level BETWEEN 1 AND 5),
    certified BOOLEAN DEFAULT FALSE,
    PRIMARY KEY (emp_id, skill_id)
);

-- Insert sample data
INSERT INTO departments (dept_name, location, budget) VALUES
('Engineering', 'New York', 1500000.00),
('Sales', 'Chicago', 1200000.00),
('Marketing', 'Los Angeles', 900000.00),
('Human Resources', 'Boston', 600000.00),
('Finance', 'San Francisco', 1100000.00),
('IT', 'Seattle', 800000.00),
('Operations', 'Austin', 700000.00);

INSERT INTO employees (first_name, last_name, email, hire_date, salary, commission_pct, manager_id, dept_id) VALUES
('John', 'Doe', 'john.doe@company.com', '2018-06-15', 85000.00, NULL, NULL, 1),
('Jane', 'Smith', 'jane.smith@company.com', '2019-03-22', 72000.00, 5.00, 1, 2),
('Robert', 'Johnson', 'robert.j@company.com', '2020-11-10', 68000.00, NULL, 1, 1),
('Emily', 'Williams', 'emily.w@company.com', '2017-08-30', 92000.00, 7.50, NULL, 3),
('Michael', 'Brown', 'michael.b@company.com', '2021-01-15', 62000.00, NULL, 1, 1),
('Sarah', 'Davis', 'sarah.d@company.com', '2016-05-20', 105000.00, 10.00, 4, 4),
('David', 'Miller', 'david.m@company.com', '2019-09-05', 78000.00, 4.00, 4, 2),
('Lisa', 'Wilson', 'lisa.w@company.com', '2020-07-12', 71000.00, NULL, 1, 5),
('James', 'Taylor', 'james.t@company.com', '2018-12-01', 83000.00, 6.00, 4, 3),
('Patricia', 'Anderson', 'patricia.a@company.com', '2021-04-18', 59000.00, NULL, 1, 1),
('William', 'Thomas', 'william.t@company.com', '2019-08-14', 76000.00, NULL, 4, 6),
('Jennifer', 'Jackson', 'jennifer.j@company.com', '2020-02-28', 69000.00, 3.00, 4, 2),
('Richard', 'White', 'richard.w@company.com', '2018-04-10', 88000.00, NULL, 1, 7),
('Maria', 'Harris', 'maria.h@company.com', '2021-11-05', 61000.00, NULL, 4, 1),
('Charles', 'Martin', 'charles.m@company.com', '2017-12-20', 95000.00, 8.00, NULL, 5);

-- Update manager relationships
UPDATE employees SET manager_id = 1 WHERE emp_id IN (2, 3, 5, 8, 10, 13);
UPDATE employees SET manager_id = 4 WHERE emp_id IN (6, 7, 9, 11, 12, 14);
UPDATE employees SET manager_id = 15 WHERE emp_id = 1; -- John reports to Charles

INSERT INTO projects (project_name, dept_id, start_date, end_date, budget, status) VALUES
('Website Redesign', 1, '2023-01-15', '2023-06-30', 50000.00, 'completed'),
('Sales Campaign Q1', 2, '2023-01-01', '2023-03-31', 30000.00, 'completed'),
('Product Launch', 3, '2023-02-01', '2023-12-31', 150000.00, 'in progress'),
('HR System Upgrade', 4, '2023-03-01', '2023-08-31', 75000.00, 'in progress'),
('Financial Audit', 5, '2023-01-10', '2023-02-28', 25000.00, 'completed'),
('Infrastructure Migration', 6, '2023-04-01', '2023-09-30', 200000.00, 'in progress'),
('Mobile App Development', 1, '2023-05-01', '2023-11-30', 180000.00, 'planned'),
('Market Research', 3, '2023-06-01', '2023-08-31', 45000.00, 'in progress'),
('Database Optimization', 6, '2023-03-15', '2023-07-15', 60000.00, 'completed');

INSERT INTO project_assignments (emp_id, project_id, role, hours_assigned, start_date, end_date) VALUES
(1, 1, 'Project Manager', 200, '2023-01-15', '2023-06-30'),
(3, 1, 'Frontend Developer', 180, '2023-01-20', '2023-06-30'),
(5, 1, 'Backend Developer', 160, '2023-01-20', '2023-06-30'),
(2, 2, 'Sales Lead', 120, '2023-01-01', '2023-03-31'),
(7, 2, 'Sales Representative', 100, '2023-01-05', '2023-03-31'),
(4, 3, 'Marketing Lead', 220, '2023-02-01', '2023-12-31'),
(9, 3, 'Content Specialist', 150, '2023-02-05', '2023-12-31'),
(6, 4, 'HR Manager', 180, '2023-03-01', '2023-08-31'),
(8, 5, 'Financial Analyst', 90, '2023-01-10', '2023-02-28'),
(1, 7, 'Technical Lead', 100, '2023-05-01', '2023-11-30'),
(3, 7, 'Mobile Developer', 140, '2023-05-01', '2023-11-30'),
(10, 1, 'QA Engineer', 120, '2023-02-01', '2023-06-30'),
(11, 6, 'System Administrator', 200, '2023-04-01', '2023-09-30'),
(12, 2, 'Sales Support', 80, '2023-01-10', '2023-03-31'),
(13, 8, 'Research Analyst', 110, '2023-06-01', '2023-08-31'),
(14, 9, 'Database Admin', 150, '2023-03-15', '2023-07-15'),
(15, 5, 'Audit Manager', 60, '2023-01-10', '2023-02-28');

INSERT INTO job_history (emp_id, dept_id, job_title, start_date, end_date) VALUES
(1, 1, 'Software Engineer', '2018-06-15', '2020-12-31'),
(1, 1, 'Senior Software Engineer', '2021-01-01', NULL),
(2, 2, 'Sales Associate', '2019-03-22', '2021-06-30'),
(2, 2, 'Sales Manager', '2021-07-01', NULL),
(4, 3, 'Marketing Specialist', '2017-08-30', '2020-05-31'),
(4, 3, 'Marketing Manager', '2020-06-01', NULL),
(6, 4, 'HR Coordinator', '2016-05-20', '2019-12-31'),
(6, 4, 'HR Manager', '2020-01-01', NULL),
(8, 5, 'Junior Financial Analyst', '2020-07-12', '2022-06-30'),
(8, 5, 'Financial Analyst', '2022-07-01', NULL),
(15, 5, 'Financial Analyst', '2017-12-20', '2020-12-31'),
(15, 5, 'Finance Manager', '2021-01-01', NULL);

INSERT INTO skills (skill_name, category) VALUES
('SQL', 'Database'),
('Python', 'Programming'),
('Java', 'Programming'),
('JavaScript', 'Programming'),
('Project Management', 'Management'),
('Sales', 'Business'),
('Marketing', 'Business'),
('Financial Analysis', 'Finance'),
('Data Analysis', 'Analytics'),
('Cloud Computing', 'IT'),
('DevOps', 'IT'),
('UI/UX Design', 'Design'),
('Machine Learning', 'Analytics'),
('Communication', 'Soft Skills'),
('Leadership', 'Soft Skills');

INSERT INTO employee_skills (emp_id, skill_id, proficiency_level, certified) VALUES
(1, 1, 5, TRUE),   -- John: SQL
(1, 2, 4, TRUE),   -- John: Python
(1, 5, 4, TRUE),   -- John: Project Management
(2, 6, 5, TRUE),   -- Jane: Sales
(2, 14, 4, FALSE), -- Jane: Communication
(3, 1, 4, TRUE),   -- Robert: SQL
(3, 4, 4, TRUE),   -- Robert: JavaScript
(4, 7, 5, TRUE),   -- Emily: Marketing
(4, 14, 5, TRUE),  -- Emily: Communication
(5, 1, 3, TRUE),   -- Michael: SQL
(5, 2, 3, FALSE),  -- Michael: Python
(6, 14, 5, TRUE),  -- Sarah: Communication
(6, 15, 4, TRUE),  -- Sarah: Leadership
(7, 6, 4, TRUE),   -- David: Sales
(8, 8, 4, TRUE),   -- Lisa: Financial Analysis
(9, 7, 4, TRUE),   -- James: Marketing
(10, 1, 3, FALSE), -- Patricia: SQL
(11, 10, 4, TRUE), -- William: Cloud Computing
(12, 6, 3, FALSE), -- Jennifer: Sales
(13, 9, 4, TRUE),  -- Richard: Data Analysis
(14, 1, 4, TRUE),  -- Maria: SQL
(15, 8, 5, TRUE),  -- Charles: Financial Analysis
(15, 15, 5, TRUE); -- Charles: Leadership

-- ====================
-- INNER JOINS
-- ====================

-- Basic INNER JOIN
SELECT 
    e.first_name,
    e.last_name,
    d.dept_name,
    e.salary
FROM employees e
INNER JOIN departments d ON e.dept_id = d.dept_id;

-- INNER JOIN with multiple tables
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    d.dept_name AS department,
    p.project_name,
    pa.role,
    pa.hours_assigned
FROM employees e
INNER JOIN departments d ON e.dept_id = d.dept_id
INNER JOIN project_assignments pa ON e.emp_id = pa.emp_id
INNER JOIN projects p ON pa.project_id = p.project_id
ORDER BY e.last_name, p.project_name;

-- INNER JOIN with WHERE clause
SELECT 
    e.first_name,
    e.last_name,
    p.project_name,
    pa.role
FROM employees e
INNER JOIN project_assignments pa ON e.emp_id = pa.emp_id
INNER JOIN projects p ON pa.project_id = p.project_id
WHERE p.status = 'in progress'
ORDER BY e.last_name;

-- INNER JOIN with aggregate functions
SELECT 
    d.dept_name,
    COUNT(e.emp_id) AS employee_count,
    AVG(e.salary) AS avg_salary,
    SUM(e.salary) AS total_salary
FROM departments d
INNER JOIN employees e ON d.dept_id = e.dept_id
GROUP BY d.dept_name
ORDER BY avg_salary DESC;

-- ====================
-- LEFT JOINS (LEFT OUTER JOINS)
-- ====================

-- LEFT JOIN to find departments with no employees
SELECT 
    d.dept_name,
    e.first_name,
    e.last_name
FROM departments d
LEFT JOIN employees e ON d.dept_id = e.dept_id
WHERE e.emp_id IS NULL;

-- LEFT JOIN with COALESCE
SELECT 
    d.dept_name,
    COALESCE(e.first_name || ' ' || e.last_name, 'No employees') AS employee_name,
    COALESCE(e.salary::TEXT, 'N/A') AS salary
FROM departments d
LEFT JOIN employees e ON d.dept_id = e.dept_id
ORDER BY d.dept_name, e.last_name;

-- LEFT JOIN with multiple tables
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    p.project_name,
    COALESCE(pa.role, 'Not assigned') AS role
FROM employees e
LEFT JOIN project_assignments pa ON e.emp_id = pa.emp_id
LEFT JOIN projects p ON pa.project_id = p.project_id
ORDER BY e.last_name, p.project_name;

-- LEFT JOIN with aggregate (count projects per employee)
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    COUNT(pa.project_id) AS project_count,
    SUM(pa.hours_assigned) AS total_hours
FROM employees e
LEFT JOIN project_assignments pa ON e.emp_id = pa.emp_id
GROUP BY e.emp_id, e.first_name, e.last_name
ORDER BY project_count DESC;

-- ====================
-- RIGHT JOINS (RIGHT OUTER JOINS)
-- ====================

-- RIGHT JOIN (same as LEFT JOIN with tables reversed)
SELECT 
    e.first_name,
    e.last_name,
    d.dept_name
FROM employees e
RIGHT JOIN departments d ON e.dept_id = d.dept_id
ORDER BY d.dept_name, e.last_name;

-- RIGHT JOIN to find employees without departments
SELECT 
    e.first_name,
    e.last_name,
    d.dept_name
FROM departments d
RIGHT JOIN employees e ON d.dept_id = e.dept_id
WHERE d.dept_id IS NULL;

-- ====================
-- FULL OUTER JOINS
-- ====================

-- FULL OUTER JOIN
SELECT 
    COALESCE(e.first_name || ' ' || e.last_name, 'No employee') AS employee,
    COALESCE(d.dept_name, 'No department') AS department
FROM employees e
FULL OUTER JOIN departments d ON e.dept_id = d.dept_id
ORDER BY employee, department;

-- FULL OUTER JOIN with WHERE to find mismatches
SELECT 
    COALESCE(e.first_name || ' ' || e.last_name, 'No employee assigned') AS employee,
    COALESCE(d.dept_name, 'No department assigned') AS department
FROM employees e
FULL OUTER JOIN departments d ON e.dept_id = d.dept_id
WHERE e.dept_id IS NULL OR d.dept_id IS NULL;

-- ====================
-- SELF JOINS
-- ====================

-- Self join to show employee-manager relationships
SELECT 
    emp.first_name || ' ' || emp.last_name AS employee,
    emp.email AS employee_email,
    mgr.first_name || ' ' || mgr.last_name AS manager,
    mgr.email AS manager_email
FROM employees emp
LEFT JOIN employees mgr ON emp.manager_id = mgr.emp_id
ORDER BY manager, employee;

-- Self join to find employees at same level (same manager)
SELECT 
    e1.first_name || ' ' || e1.last_name AS employee1,
    e2.first_name || ' ' || e2.last_name AS employee2,
    mgr.first_name || ' ' || mgr.last_name AS manager
FROM employees e1
INNER JOIN employees e2 ON e1.manager_id = e2.manager_id AND e1.emp_id < e2.emp_id
LEFT JOIN employees mgr ON e1.manager_id = mgr.emp_id
ORDER BY manager, employee1;

-- Self join to find employee hierarchy chain
WITH RECURSIVE emp_hierarchy AS (
    SELECT 
        emp_id,
        first_name,
        last_name,
        manager_id,
        1 AS level,
        ARRAY[emp_id] AS path,
        first_name || ' ' || last_name AS full_name
    FROM employees
    WHERE manager_id IS NULL
    
    UNION ALL
    
    SELECT 
        e.emp_id,
        e.first_name,
        e.last_name,
        e.manager_id,
        eh.level + 1,
        eh.path || e.emp_id,
        eh.full_name || ' -> ' || e.first_name || ' ' || e.last_name
    FROM employees e
    INNER JOIN emp_hierarchy eh ON e.manager_id = eh.emp_id
)
SELECT 
    full_name AS reporting_chain,
    level
FROM emp_hierarchy
ORDER BY path;

-- ====================
-- CROSS JOINS
-- ====================

-- CROSS JOIN (Cartesian product)
SELECT 
    e.first_name,
    d.dept_name
FROM employees e
CROSS JOIN departments d
WHERE e.dept_id = 1  -- Limit results
LIMIT 10;

-- CROSS JOIN for generating combinations
SELECT 
    s1.skill_name AS skill1,
    s2.skill_name AS skill2
FROM skills s1
CROSS JOIN skills s2
WHERE s1.skill_id < s2.skill_id
AND s1.category = s2.category
LIMIT 10;

-- ====================
-- NATURAL JOINS
-- ====================

-- NATURAL JOIN (joins on columns with same name)
-- Note: Use with caution as it joins on ALL matching column names
SELECT 
    e.first_name,
    e.last_name,
    jh.job_title,
    jh.start_date
FROM employees e
NATURAL JOIN job_history jh
ORDER BY e.last_name, jh.start_date;

-- ====================
-- LATERAL JOINS
-- ====================

-- LATERAL JOIN (subquery can reference columns from preceding tables)
SELECT 
    e.first_name,
    e.last_name,
    recent_jobs.job_title,
    recent_jobs.start_date
FROM employees e
CROSS JOIN LATERAL (
    SELECT 
        jh.job_title,
        jh.start_date
    FROM job_history jh
    WHERE jh.emp_id = e.emp_id
    ORDER BY jh.start_date DESC
    LIMIT 2
) AS recent_jobs
ORDER BY e.last_name, recent_jobs.start_date DESC;

-- LATERAL JOIN with JSON functions
SELECT 
    e.first_name,
    e.last_name,
    skill_info.skill_name,
    skill_info.proficiency_level
FROM employees e
CROSS JOIN LATERAL (
    SELECT 
        s.skill_name,
        es.proficiency_level
    FROM employee_skills es
    JOIN skills s ON es.skill_id = s.skill_id
    WHERE es.emp_id = e.emp_id
    ORDER BY es.proficiency_level DESC
    LIMIT 3
) AS skill_info
ORDER BY e.last_name, skill_info.proficiency_level DESC;

-- ====================
-- SCALAR SUBQUERIES
-- ====================

-- Scalar subquery in SELECT
SELECT 
    first_name,
    last_name,
    salary,
    (SELECT AVG(salary) FROM employees) AS company_avg,
    salary - (SELECT AVG(salary) FROM employees) AS diff_from_avg
FROM employees;

-- Scalar subquery in WHERE
SELECT 
    first_name,
    last_name,
    salary
FROM employees
WHERE salary > (SELECT AVG(salary) FROM employees);

-- Scalar subquery with multiple values (using IN)
SELECT 
    first_name,
    last_name,
    dept_id
FROM employees
WHERE dept_id IN (SELECT dept_id FROM departments WHERE budget > 1000000);

-- ====================
-- CORRELATED SUBQUERIES
-- ====================

-- Correlated subquery to find employees earning more than department average
SELECT 
    e1.first_name,
    e1.last_name,
    e1.salary,
    d.dept_name,
    (SELECT AVG(e2.salary) 
     FROM employees e2 
     WHERE e2.dept_id = e1.dept_id) AS dept_avg_salary
FROM employees e1
JOIN departments d ON e1.dept_id = d.dept_id
WHERE e1.salary > (SELECT AVG(e2.salary) 
                   FROM employees e2 
                   WHERE e2.dept_id = e1.dept_id)
ORDER BY e1.dept_id, e1.salary DESC;

-- Correlated subquery with EXISTS
SELECT 
    d.dept_name,
    d.location
FROM departments d
WHERE EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.dept_id = d.dept_id
    AND e.salary > 80000
);

-- Correlated subquery with NOT EXISTS
SELECT 
    d.dept_name
FROM departments d
WHERE NOT EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.dept_id = d.dept_id
    AND e.hire_date < '2020-01-01'
);

-- ====================
-- ROW SUBQUERIES
-- ====================

-- Row subquery (returns multiple columns)
SELECT 
    first_name,
    last_name,
    dept_id,
    salary
FROM employees
WHERE (dept_id, salary) IN (
    SELECT dept_id, MAX(salary)
    FROM employees
    GROUP BY dept_id
);

-- ====================
-- TABLE SUBQUERIES (Derived Tables)
-- ====================

-- Derived table in FROM clause
SELECT 
    dept_stats.dept_name,
    dept_stats.employee_count,
    dept_stats.avg_salary
FROM (
    SELECT 
        d.dept_name,
        COUNT(e.emp_id) AS employee_count,
        AVG(e.salary) AS avg_salary
    FROM departments d
    LEFT JOIN employees e ON d.dept_id = e.dept_id
    GROUP BY d.dept_name
) AS dept_stats
WHERE dept_stats.employee_count > 0
ORDER BY dept_stats.avg_salary DESC;

-- Multiple derived tables
SELECT 
    emp_info.full_name,
    emp_info.department,
    project_info.project_count,
    project_info.total_hours
FROM (
    SELECT 
        e.emp_id,
        e.first_name || ' ' || e.last_name AS full_name,
        d.dept_name AS department
    FROM employees e
    JOIN departments d ON e.dept_id = d.dept_id
) AS emp_info
LEFT JOIN (
    SELECT 
        pa.emp_id,
        COUNT(pa.project_id) AS project_count,
        SUM(pa.hours_assigned) AS total_hours
    FROM project_assignments pa
    GROUP BY pa.emp_id
) AS project_info ON emp_info.emp_id = project_info.emp_id
ORDER BY project_info.total_hours DESC NULLS LAST;

-- ====================
-- COMMON TABLE EXPRESSIONS (CTEs)
-- ====================

-- Simple CTE
WITH high_salary_employees AS (
    SELECT *
    FROM employees
    WHERE salary > 80000
)
SELECT 
    hse.first_name,
    hse.last_name,
    hse.salary,
    d.dept_name
FROM high_salary_employees hse
JOIN departments d ON hse.dept_id = d.dept_id
ORDER BY hse.salary DESC;

-- Multiple CTEs
WITH 
dept_summary AS (
    SELECT 
        dept_id,
        COUNT(*) AS emp_count,
        AVG(salary) AS avg_salary
    FROM employees
    GROUP BY dept_id
),
project_summary AS (
    SELECT 
        dept_id,
        COUNT(*) AS project_count,
        SUM(budget) AS total_budget
    FROM projects
    GROUP BY dept_id
)
SELECT 
    d.dept_name,
    COALESCE(ds.emp_count, 0) AS employee_count,
    COALESCE(ds.avg_salary, 0) AS avg_salary,
    COALESCE(ps.project_count, 0) AS project_count,
    COALESCE(ps.total_budget, 0) AS total_budget
FROM departments d
LEFT JOIN dept_summary ds ON d.dept_id = ds.dept_id
LEFT JOIN project_summary ps ON d.dept_id = ps.dept_id
ORDER BY d.dept_name;

-- Recursive CTE for organizational hierarchy
WITH RECURSIVE org_chart AS (
    -- Anchor: top-level managers (those who don't report to anyone)
    SELECT 
        emp_id,
        first_name,
        last_name,
        manager_id,
        1 AS level,
        first_name || ' ' || last_name AS path
    FROM employees
    WHERE manager_id IS NULL
    
    UNION ALL
    
    -- Recursive: employees reporting to managers
    SELECT 
        e.emp_id,
        e.first_name,
        e.last_name,
        e.manager_id,
        oc.level + 1,
        oc.path || ' -> ' || e.first_name || ' ' || e.last_name
    FROM employees e
    INNER JOIN org_chart oc ON e.manager_id = oc.emp_id
)
SELECT 
    level,
    REPEAT('  ', level - 1) || first_name || ' ' || last_name AS employee,
    path AS reporting_chain
FROM org_chart
ORDER BY path;

-- ====================
-- SEMI-JOINS and ANTI-JOINS
-- ====================

-- SEMI-JOIN using EXISTS (employees with skills)
SELECT 
    e.first_name,
    e.last_name,
    e.email
FROM employees e
WHERE EXISTS (
    SELECT 1
    FROM employee_skills es
    WHERE es.emp_id = e.emp_id
    AND es.proficiency_level >= 4
);

-- ANTI-JOIN using NOT EXISTS (employees without skills)
SELECT 
    e.first_name,
    e.last_name,
    e.email
FROM employees e
WHERE NOT EXISTS (
    SELECT 1
    FROM employee_skills es
    WHERE es.emp_id = e.emp_id
);

-- SEMI-JOIN using IN
SELECT 
    first_name,
    last_name,
    dept_id
FROM employees
WHERE dept_id IN (
    SELECT dept_id
    FROM departments
    WHERE location IN ('New York', 'San Francisco')
);

-- ANTI-JOIN using NOT IN
SELECT 
    first_name,
    last_name,
    dept_id
FROM employees
WHERE dept_id NOT IN (
    SELECT dept_id
    FROM departments
    WHERE location = 'New York'
);

-- ====================
-- COMPLEX JOIN PATTERNS
-- ====================

-- Employees with their skills and projects
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    d.dept_name AS department,
    STRING_AGG(DISTINCT s.skill_name, ', ') AS skills,
    STRING_AGG(DISTINCT p.project_name, ', ') AS projects
FROM employees e
LEFT JOIN departments d ON e.dept_id = d.dept_id
LEFT JOIN employee_skills es ON e.emp_id = es.emp_id
LEFT JOIN skills s ON es.skill_id = s.skill_id
LEFT JOIN project_assignments pa ON e.emp_id = pa.emp_id
LEFT JOIN projects p ON pa.project_id = p.project_id
GROUP BY e.emp_id, e.first_name, e.last_name, d.dept_name
ORDER BY e.last_name;

-- Department summary with employee and project info
SELECT 
    d.dept_name,
    d.location,
    COUNT(DISTINCT e.emp_id) AS employee_count,
    COUNT(DISTINCT p.project_id) AS active_project_count,
    SUM(p.budget) AS total_project_budget,
    AVG(e.salary) AS avg_salary,
    STRING_AGG(DISTINCT s.skill_name, ', ') AS department_skills
FROM departments d
LEFT JOIN employees e ON d.dept_id = e.dept_id
LEFT JOIN projects p ON d.dept_id = p.dept_id AND p.status = 'in progress'
LEFT JOIN employee_skills es ON e.emp_id = es.emp_id
LEFT JOIN skills s ON es.skill_id = s.skill_id AND es.proficiency_level >= 4
GROUP BY d.dept_id, d.dept_name, d.location
ORDER BY total_project_budget DESC NULLS LAST;

-- ====================
-- WINDOW FUNCTIONS WITH JOINS
-- ====================

-- Employees with department ranking
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    d.dept_name,
    e.salary,
    RANK() OVER (PARTITION BY e.dept_id ORDER BY e.salary DESC) AS dept_salary_rank,
    RANK() OVER (ORDER BY e.salary DESC) AS company_salary_rank
FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
ORDER BY d.dept_name, dept_salary_rank;

-- Running total of salaries by department
SELECT 
    d.dept_name,
    e.first_name || ' ' || e.last_name AS employee_name,
    e.salary,
    SUM(e.salary) OVER (PARTITION BY e.dept_id ORDER BY e.salary DESC) AS running_total,
    SUM(e.salary) OVER (PARTITION BY e.dept_id) AS dept_total
FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
ORDER BY d.dept_name, e.salary DESC;

-- ====================
-- PERFORMANCE OPTIMIZATION TIPS
-- ====================

-- 1. Create indexes on join columns
CREATE INDEX idx_employees_dept_id ON employees(dept_id);
CREATE INDEX idx_employees_manager_id ON employees(manager_id);
CREATE INDEX idx_project_assignments_emp_id ON project_assignments(emp_id);
CREATE INDEX idx_project_assignments_project_id ON project_assignments(project_id);

-- 2. Use EXPLAIN to analyze join plans
EXPLAIN 
SELECT e.first_name, e.last_name, d.dept_name
FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
WHERE d.location = 'New York';

-- 3. Consider join order for large tables
-- Put smaller tables first in INNER JOINs

-- 4. Use appropriate join type
-- Use INNER JOIN when you need matches in both tables
-- Use LEFT JOIN when you need all rows from left table
-- Use EXISTS instead of IN for large subqueries

-- 5. Avoid Cartesian products (CROSS JOIN without WHERE)

-- 6. Use covering indexes
CREATE INDEX idx_covering_employee_dept ON employees(dept_id) INCLUDE (first_name, last_name, salary);

-- ====================
-- CLEANUP
-- ====================

-- Drop all objects
DROP TABLE IF EXISTS employee_skills CASCADE;
DROP TABLE IF EXISTS skills CASCADE;
DROP TABLE IF EXISTS job_history CASCADE;
DROP TABLE IF EXISTS project_assignments CASCADE;
DROP TABLE IF EXISTS projects CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS departments CASCADE;

-- Note: Database drop should be done separately
-- DROP DATABASE joins_demo;