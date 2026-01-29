-- ============================================
-- 2. BASIC DATA TYPES
-- ============================================

-- Create a table demonstrating all PostgreSQL data types
CREATE TABLE data_types_demo (
    -- Numeric types
    id SERIAL PRIMARY KEY,                          -- Auto-increment integer
    small_int_column SMALLINT,                      -- 2 bytes, -32768 to +32767
    int_column INTEGER,                             -- 4 bytes, -2147483648 to +2147483647
    big_int_column BIGINT,                          -- 8 bytes, -9223372036854775808 to +9223372036854775807
    decimal_column DECIMAL(10, 2),                  -- Exact numeric, 10 digits with 2 decimal places
    numeric_column NUMERIC(8, 4),                   -- Exact numeric, 8 digits with 4 decimal places
    real_column REAL,                               -- 4-byte floating point, 6 decimal digits precision
    double_column DOUBLE PRECISION,                 -- 8-byte floating point, 15 decimal digits precision
    
    -- Monetary type
    price MONEY,                                    -- Currency amount
    
    -- Character types
    char_column CHAR(10),                           -- Fixed-length, blank padded
    varchar_column VARCHAR(255),                    -- Variable-length with limit
    text_column TEXT,                               -- Variable unlimited length
    
    -- Binary data
    bytea_column BYTEA,                             -- Binary data ("byte array")
    
    -- Date/Time types
    date_column DATE,                               -- Date only (no time)
    time_column TIME,                               -- Time of day (no date)
    time_tz_column TIME WITH TIME ZONE,             -- Time with time zone
    timestamp_column TIMESTAMP,                     -- Date and time (no time zone)
    timestamp_tz_column TIMESTAMP WITH TIME ZONE,   -- Date and time with time zone
    interval_column INTERVAL,                       -- Time interval
    
    -- Boolean type
    is_active BOOLEAN,                              -- TRUE, FALSE, or NULL
    
    -- Enumerated types
    status user_status,                             -- Custom enumerated type (created below)
    
    -- Geometric types
    point_column POINT,                             -- Geometric point (x, y)
    line_column LINE,                               -- Infinite line
    lseg_column LSEG,                               -- Line segment
    box_column BOX,                                 -- Rectangular box
    path_column PATH,                               -- Open or closed geometric path
    polygon_column POLYGON,                         -- Closed geometric path
    circle_column CIRCLE,                           -- Circle
    
    -- Network address types
    inet_column INET,                               -- IPv4 or IPv6 host address
    cidr_column CIDR,                               -- IPv4 or IPv6 network address
    macaddr_column MACADDR,                         -- MAC address
    
    -- Bit string types
    bit_column BIT(8),                              -- Fixed-length bit string
    varbit_column BIT VARYING(16),                  -- Variable-length bit string
    
    -- Text search types
    tsvector_column TSVECTOR,                       -- Text search document
    tsquery_column TSQUERY,                         -- Text search query
    
    -- UUID type
    uuid_column UUID,                               -- Universally unique identifier
    
    -- XML type
    xml_column XML,                                 -- XML data
    
    -- JSON types
    json_column JSON,                               -- JSON data (stored as text)
    jsonb_column JSONB,                             -- Binary JSON data (recommended)
    
    -- Arrays
    int_array INTEGER[],                            -- Array of integers
    text_array TEXT[],                              -- Array of text
    multidim_array INTEGER[][],                     -- Multidimensional array
    
    -- Range types
    int_range INT4RANGE,                            -- Range of integers
    date_range DATERANGE,                           -- Range of dates
    ts_range TSRANGE,                               -- Range of timestamps
    num_range NUMRANGE,                             -- Range of numerics
    
    -- Composite types (user-defined)
    address address_type,                           -- Custom composite type (created below)
    
    -- Object identifier types
    oid_column OID,                                 -- Object identifier
    regproc_column REGPROC,                         -- Function name
    regclass_column REGCLASS                        -- Relation name
);

-- Create enumerated type
CREATE TYPE user_status AS ENUM ('active', 'inactive', 'pending', 'suspended');

-- Create composite type
CREATE TYPE address_type AS (
    street TEXT,
    city TEXT,
    state CHAR(2),
    zip_code VARCHAR(10),
    country TEXT
);

-- Insert sample data demonstrating data types
INSERT INTO data_types_demo (
    small_int_column, int_column, big_int_column,
    decimal_column, numeric_column, real_column, double_column,
    price,
    char_column, varchar_column, text_column,
    bytea_column,
    date_column, time_column, time_tz_column,
    timestamp_column, timestamp_tz_column, interval_column,
    is_active,
    status,
    point_column, line_column, lseg_column, box_column,
    path_column, polygon_column, circle_column,
    inet_column, cidr_column, macaddr_column,
    bit_column, varbit_column,
    tsvector_column, tsquery_column,
    uuid_column,
    xml_column,
    json_column, jsonb_column,
    int_array, text_array, multidim_array,
    int_range, date_range, ts_range, num_range,
    address,
    oid_column, regproc_column, regclass_column
) VALUES (
    1000, 1000000, 10000000000,
    1234.56, 1234.5678, 123.456, 12345.6789,
    99.99,
    'Fixed', 'Variable length text', 'This is a longer text field that can contain multiple paragraphs...',
    E'\\xDEADBEEF'::bytea,
    '2023-12-25', '14:30:00', '14:30:00+05:30',
    '2023-12-25 14:30:00', '2023-12-25 14:30:00+05:30', '1 year 2 months 3 days',
    TRUE,
    'active',
    point(10, 20), 
    line '{(0,0),(1,1)}', 
    lseg '[(0,0),(10,10)]', 
    box '((0,0),(10,10))',
    path '((0,0),(1,1),(2,0))', 
    polygon '((0,0),(1,1),(2,0))', 
    circle '((0,0),10)',
    '192.168.1.1', '192.168.1.0/24', '08:00:2b:01:02:03',
    B'10101010', B'110011001100',
    to_tsvector('english', 'quick brown fox jumps'), 
    to_tsquery('english', 'fox & jumps'),
    'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11',
    '<book><title>PostgreSQL Guide</title><author>John Doe</author></book>',
    '{"name": "John", "age": 30, "city": "New York"}',
    '{"name": "Jane", "age": 25, "city": "London"}',
    '{1,2,3,4,5}', '{"apple","banana","orange"}', '{{1,2,3},{4,5,6},{7,8,9}}',
    '[1,10]', '[2023-01-01,2023-12-31]', 
    '[2023-01-01 00:00:00,2023-12-31 23:59:59]', '[100.0,200.0]',
    ROW('123 Main St', 'New York', 'NY', '10001', 'USA'),
    12345, 'lower', 'data_types_demo'::regclass
);

-- Query data types
SELECT * FROM data_types_demo;

-- Type conversion examples
SELECT 
    -- String to number
    CAST('123.45' AS DECIMAL(10,2)) as string_to_decimal,
    '123.45'::DECIMAL(10,2) as using_colon_cast,
    
    -- Number to string
    123.45::TEXT as number_to_text,
    to_char(123.45, '999D99') as formatted_number,
    
    -- Date conversions
    '2023-12-25'::DATE as string_to_date,
    CURRENT_DATE::TEXT as date_to_string,
    to_char(CURRENT_DATE, 'DD-Mon-YYYY') as formatted_date,
    
    -- Timestamp conversions
    NOW()::DATE as timestamp_to_date,
    EXTRACT(YEAR FROM NOW()) as extract_year,
    EXTRACT(MONTH FROM NOW()) as extract_month,
    EXTRACT(DAY FROM NOW()) as extract_day,
    
    -- Interval operations
    NOW() + INTERVAL '1 day' as tomorrow,
    NOW() - INTERVAL '2 hours' as two_hours_ago,
    
    -- JSON operations
    json_column->>'name' as json_name,
    jsonb_column->'city' as jsonb_city,
    
    -- Array operations
    int_array[1] as first_array_element,
    array_length(int_array, 1) as array_length,
    
    -- Range operations
    lower(int_range) as range_start,
    upper(int_range) as range_end,
    
    -- Network address
    family(inet_column) as ip_family,
    host(inet_column) as ip_host,
    
    -- Geometric operations
    area(box_column) as box_area,
    center(circle_column) as circle_center

FROM data_types_demo;

-- Create table with default values
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) DEFAULT 0.00,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_available BOOLEAN DEFAULT TRUE,
    tags TEXT[] DEFAULT '{}',
    metadata JSONB DEFAULT '{}'
);

-- Type-specific functions
SELECT 
    -- String functions
    LENGTH('Hello World') as str_length,
    UPPER('hello') as upper_case,
    LOWER('HELLO') as lower_case,
    SUBSTRING('Hello World' FROM 7 FOR 5) as substring,
    REPLACE('Hello World', 'World', 'PostgreSQL') as replace_str,
    CONCAT('Hello', ' ', 'World') as concat_str,
    
    -- Numeric functions
    ABS(-10) as absolute,
    ROUND(123.456, 2) as rounded,
    CEIL(123.456) as ceiling,
    FLOOR(123.456) as floor,
    POWER(2, 3) as power,
    SQRT(25) as square_root,
    
    -- Date functions
    CURRENT_DATE as current_date,
    CURRENT_TIME as current_time,
    CURRENT_TIMESTAMP as current_timestamp,
    AGE('2023-12-25', '2023-01-01') as age_interval,
    DATE_PART('year', CURRENT_DATE) as year_part,
    DATE_TRUNC('month', CURRENT_DATE) as month_trunc,
    
    -- JSON functions
    jsonb_build_object('name', 'John', 'age', 30) as build_json,
    jsonb_array_elements('[1,2,3]'::jsonb) as json_array,
    
    -- Array functions
    array_append(ARRAY[1,2,3], 4) as append_array,
    array_prepend(0, ARRAY[1,2,3]) as prepend_array,
    array_cat(ARRAY[1,2], ARRAY[3,4]) as concat_arrays,
    unnest(ARRAY['a','b','c']) as unnest_array,
    
    -- Network functions
    network('192.168.1.100/24') as network_addr,
    broadcast('192.168.1.100/24') as broadcast_addr,
    
    -- UUID functions
    gen_random_uuid() as random_uuid,
    uuid_generate_v4() as uuid_v4  -- requires uuid-ossp extension

FROM data_types_demo LIMIT 1;

-- Create table with auto-generated values
CREATE TABLE logs (
    id BIGSERIAL PRIMARY KEY,  -- Big auto-increment
    event_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    event_data JSONB,
    ip_address INET,
    user_agent TEXT
);

-- Create table with computed columns (generated columns)
CREATE TABLE employees (
    id SERIAL PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    salary DECIMAL(10,2),
    bonus DECIMAL(10,2),
    full_name VARCHAR(101) GENERATED ALWAYS AS (first_name || ' ' || last_name) STORED,
    total_compensation DECIMAL(10,2) GENERATED ALWAYS AS (salary + COALESCE(bonus, 0)) STORED
);

-- Insert into employees
INSERT INTO employees (first_name, last_name, salary, bonus) VALUES
('John', 'Doe', 50000, 5000),
('Jane', 'Smith', 60000, NULL);

SELECT * FROM employees;

-- Type-safe operations
SELECT 
    10 + 20 as integer_addition,
    10.5 + 20.3 as decimal_addition,
    'Hello ' || 'World' as string_concatenation,
    DATE '2023-12-25' + INTERVAL '1 day' as date_addition,
    POINT(1,2) + POINT(3,4) as point_addition

FROM data_types_demo LIMIT 1;

-- Clean up
DROP TABLE IF EXISTS data_types_demo CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS logs CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TYPE IF EXISTS user_status CASCADE;
DROP TYPE IF EXISTS address_type CASCADE;