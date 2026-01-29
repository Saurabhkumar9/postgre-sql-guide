-- ============================================
-- 1. POSTGRESQL INSTALLATION & SETUP
-- ============================================

-- Check PostgreSQL version
SELECT version();

-- List all databases
\l
-- or
SELECT datname FROM pg_database;

-- Create a new database
CREATE DATABASE company_db;
CREATE DATABASE ecommerce_db WITH ENCODING 'UTF8' LC_COLLATE='en_US.utf8' LC_CTYPE='en_US.utf8';

-- Connect to a database
\c company_db

-- List all tables in current database
\dt
-- or
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;

-- List all schemas
\dn
-- or
SELECT schema_name FROM information_schema.schemata;

-- Create a new schema
CREATE SCHEMA hr;
CREATE SCHEMA finance AUTHORIZATION postgres;

-- Set search path
SET search_path TO hr, public;

-- User and role management
-- Create a new role
CREATE ROLE read_only WITH LOGIN PASSWORD 'secure_password' NOSUPERUSER NOCREATEDB NOCREATEROLE;

-- Create a user (roles with login privilege)
CREATE USER app_user WITH PASSWORD 'app_password' VALID UNTIL '2024-12-31';

-- Grant privileges
GRANT CONNECT ON DATABASE company_db TO read_only;
GRANT USAGE ON SCHEMA public TO read_only;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO read_only;

-- Create a group role
CREATE ROLE managers;
GRANT managers TO user1, user2;

-- Alter user properties
ALTER USER app_user WITH PASSWORD 'new_password';
ALTER USER app_user VALID UNTIL '2025-12-31';
ALTER USER app_user SET search_path TO hr;

-- View active connections
SELECT * FROM pg_stat_activity;

-- View database size
SELECT pg_size_pretty(pg_database_size('company_db')) as size;

-- View table sizes
SELECT 
    table_name,
    pg_size_pretty(pg_relation_size(quote_ident(table_name))) as size,
    pg_size_pretty(pg_total_relation_size(quote_ident(table_name))) as total_size
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY pg_total_relation_size(quote_ident(table_name)) DESC;

-- Configuration parameters
SHOW shared_buffers;
SHOW work_mem;
SHOW maintenance_work_mem;
SHOW effective_cache_size;

-- Set configuration parameter
SET work_mem = '16MB';

-- PostgreSQL extensions
-- List available extensions
SELECT * FROM pg_available_extensions;

-- Install common extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "postgis";
CREATE EXTENSION IF NOT EXISTS "tablefunc";

-- View installed extensions
\dx
-- or
SELECT * FROM pg_extension;

-- Backup commands (to be run in terminal, not SQL)
-- pg_dump company_db > backup.sql
-- pg_dump -Fc company_db > backup.dump  -- custom format
-- pg_dumpall > all_databases.sql

-- Restore commands (to be run in terminal, not SQL)
-- psql company_db < backup.sql
-- pg_restore -d company_db backup.dump

-- Monitoring queries
-- Long running queries
SELECT 
    pid,
    usename,
    application_name,
    client_addr,
    state,
    query_start,
    now() - query_start as duration,
    query
FROM pg_stat_activity 
WHERE state = 'active' 
ORDER BY duration DESC;

-- Locks information
SELECT 
    locktype,
    relation::regclass,
    mode,
    granted,
    pid,
    usename
FROM pg_locks l
JOIN pg_stat_activity a ON l.pid = a.pid
WHERE relation::regclass IS NOT NULL;

-- Vacuum information
SELECT 
    schemaname,
    relname,
    n_live_tup,
    n_dead_tup,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables;

-- Performance statistics
SELECT 
    schemaname,
    relname,
    seq_scan,
    seq_tup_read,
    idx_scan,
    idx_tup_fetch,
    n_tup_ins,
    n_tup_upd,
    n_tup_del,
    n_tup_hot_upd
FROM pg_stat_user_tables;

-- Index usage statistics
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes;

-- Create tablespace
CREATE TABLESPACE fast_disk LOCATION '/ssd/postgresql/data';

-- Create database in tablespace
CREATE DATABASE fast_db TABLESPACE fast_disk;

-- View tablespace information
SELECT * FROM pg_tablespace;

-- PostgreSQL service commands (system level)
-- sudo systemctl start postgresql
-- sudo systemctl stop postgresql
-- sudo systemctl restart postgresql
-- sudo systemctl status postgresql

-- Connection string format
-- postgresql://username:password@hostname:port/database
-- Example: postgresql://app_user:password@localhost:5432/company_db

-- Environment variables
-- PGHOST, PGPORT, PGUSER, PGPASSWORD, PGDATABASE

-- Useful psql commands
-- \? - Show help
-- \h - SQL help
-- \timing - Toggle timing
-- \x - Toggle expanded display
-- \pset border 2 - Set border style
-- \watch 5 - Execute query every 5 seconds
-- \copy - Import/export data
-- \i filename - Execute SQL file
-- \o filename - Redirect output to file
-- \e - Edit query in external editor

-- Sample configuration for postgresql.conf (optimized for 8GB RAM)
/*
shared_buffers = 2GB
effective_cache_size = 6GB
work_mem = 16MB
maintenance_work_mem = 512MB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
random_page_cost = 1.1
effective_io_concurrency = 200
max_connections = 100
*/

-- Create a .pgpass file for password management
-- Format: hostname:port:database:username:password
-- Example: localhost:5432:company_db:app_user:password

-- Set file permissions for .pgpass
-- chmod 600 ~/.pgpass

-- View PostgreSQL logs location
SHOW log_directory;
SHOW log_filename;

-- Enable query logging
-- In postgresql.conf:
-- log_statement = 'all'  -- log all queries
-- log_duration = on      -- log query duration
-- log_min_duration_statement = 1000  -- log queries taking > 1 second

-- Create database connection pool with pgBouncer (external tool)
/*
[databases]
company_db = host=localhost port=5432 dbname=company_db

[pgbouncer]
pool_mode = transaction
max_client_conn = 100
default_pool_size = 20
*/

-- Use SSL connections
-- In postgresql.conf:
-- ssl = on
-- ssl_cert_file = 'server.crt'
-- ssl_key_file = 'server.key'

-- Connect with SSL:
-- psql "host=localhost port=5432 dbname=company_db user=app_user sslmode=require"