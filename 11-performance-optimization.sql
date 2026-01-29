-- ============================================================
-- SQL Performance Optimization
-- Comprehensive guide to SQL query optimization, indexing, and performance tuning
-- ============================================================

-- Enable performance monitoring
SET STATISTICS TIME ON;
SET STATISTICS IO ON;
SET SHOWPLAN_TEXT ON;

-- ==================== 1. INDEXING STRATEGIES ====================

-- Create sample tables for demonstration
CREATE DATABASE PerformanceDemo;
GO

USE PerformanceDemo;
GO

-- Create large tables for testing
CREATE TABLE Customers (
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    FirstName NVARCHAR(50) NOT NULL,
    LastName NVARCHAR(50) NOT NULL,
    Email NVARCHAR(100) UNIQUE,
    Phone VARCHAR(20),
    Address NVARCHAR(200),
    City NVARCHAR(50),
    State CHAR(2),
    ZipCode VARCHAR(10),
    Country NVARCHAR(50) DEFAULT 'USA',
    CreatedDate DATETIME DEFAULT GETDATE(),
    ModifiedDate DATETIME DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1,
    CustomerType VARCHAR(20) CHECK (CustomerType IN ('Regular', 'Premium', 'VIP')),
    CreditLimit DECIMAL(18,2),
    LastPurchaseDate DATETIME
);

CREATE TABLE Orders (
    OrderID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    OrderDate DATETIME DEFAULT GETDATE(),
    RequiredDate DATETIME,
    ShippedDate DATETIME,
    Status VARCHAR(20) DEFAULT 'Pending',
    SubTotal DECIMAL(18,2) NOT NULL,
    Tax DECIMAL(18,2) DEFAULT 0,
    Shipping DECIMAL(18,2) DEFAULT 0,
    TotalAmount DECIMAL(18,2) NOT NULL,
    PaymentMethod VARCHAR(20),
    PaymentStatus VARCHAR(20) DEFAULT 'Unpaid',
    Notes NVARCHAR(500),
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID)
);

CREATE TABLE OrderDetails (
    OrderDetailID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    ProductName NVARCHAR(100) NOT NULL,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(18,2) NOT NULL,
    Discount DECIMAL(5,2) DEFAULT 0,
    LineTotal AS (Quantity * UnitPrice * (1 - Discount/100)),
    CONSTRAINT FK_OrderDetails_Orders FOREIGN KEY (OrderID) REFERENCES Orders(OrderID) ON DELETE CASCADE
);

CREATE TABLE Products (
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    ProductName NVARCHAR(100) NOT NULL,
    CategoryID INT,
    SupplierID INT,
    UnitPrice DECIMAL(18,2) NOT NULL,
    UnitsInStock INT DEFAULT 0,
    UnitsOnOrder INT DEFAULT 0,
    ReorderLevel INT DEFAULT 10,
    Discontinued BIT DEFAULT 0,
    CreatedDate DATETIME DEFAULT GETDATE(),
    ModifiedDate DATETIME DEFAULT GETDATE()
);

-- Populate with sample data (100,000 customers, 1,000,000 orders)
DECLARE @i INT = 1;
WHILE @i <= 100000
BEGIN
    INSERT INTO Customers (FirstName, LastName, Email, City, State, CustomerType, CreditLimit)
    VALUES (
        'FirstName' + CAST(@i AS VARCHAR),
        'LastName' + CAST(@i AS VARCHAR),
        'email' + CAST(@i AS VARCHAR) + '@example.com',
        CASE WHEN @i % 10 = 0 THEN 'New York' 
             WHEN @i % 10 = 1 THEN 'Los Angeles'
             WHEN @i % 10 = 2 THEN 'Chicago'
             WHEN @i % 10 = 3 THEN 'Houston'
             WHEN @i % 10 = 4 THEN 'Phoenix'
             WHEN @i % 10 = 5 THEN 'Philadelphia'
             WHEN @i % 10 = 6 THEN 'San Antonio'
             WHEN @i % 10 = 7 THEN 'San Diego'
             WHEN @i % 10 = 8 THEN 'Dallas'
             ELSE 'San Jose' END,
        CASE WHEN @i % 50 = 0 THEN 'CA'
             WHEN @i % 50 = 1 THEN 'TX'
             WHEN @i % 50 = 2 THEN 'NY'
             WHEN @i % 50 = 3 THEN 'FL'
             WHEN @i % 50 = 4 THEN 'IL'
             ELSE 'OH' END,
        CASE WHEN @i % 100 = 0 THEN 'VIP'
             WHEN @i % 20 = 0 THEN 'Premium'
             ELSE 'Regular' END,
        CASE WHEN @i % 100 = 0 THEN 10000
             WHEN @i % 20 = 0 THEN 5000
             ELSE 1000 END
    );
    
    SET @i = @i + 1;
END;
GO

-- ==================== 2. BASIC INDEXES ====================

-- Clustered Index (automatically created on PRIMARY KEY)
-- Non-clustered indexes
CREATE INDEX IX_Customers_LastName ON Customers(LastName);
CREATE INDEX IX_Customers_City_State ON Customers(City, State);
CREATE INDEX IX_Customers_CustomerType ON Customers(CustomerType) INCLUDE (FirstName, LastName, Email);
CREATE INDEX IX_Customers_Email ON Customers(Email) WITH (FILLFACTOR = 80);

-- Filtered index for active customers
CREATE INDEX IX_Customers_Active ON Customers(CustomerID) WHERE IsActive = 1;

-- Index on Orders table
CREATE INDEX IX_Orders_CustomerID ON Orders(CustomerID);
CREATE INDEX IX_Orders_OrderDate ON Orders(OrderDate DESC);
CREATE INDEX IX_Orders_Status ON Orders(Status) INCLUDE (TotalAmount, OrderDate);
CREATE INDEX IX_Orders_TotalAmount ON Orders(TotalAmount DESC);

-- Composite index for date range queries
CREATE INDEX IX_Orders_Dates ON Orders(OrderDate, ShippedDate, RequiredDate);

-- ==================== 3. INDEX MAINTENANCE ====================

-- Check index fragmentation
SELECT 
    OBJECT_NAME(ips.object_id) AS TableName,
    i.name AS IndexName,
    ips.index_type_desc AS IndexType,
    ips.avg_fragmentation_in_percent AS FragmentationPercent,
    ips.page_count AS PageCount,
    ips.record_count AS RecordCount
FROM sys.dm_db_index_physical_stats(
    DB_ID('PerformanceDemo'), 
    NULL, NULL, NULL, 'DETAILED') ips
INNER JOIN sys.indexes i ON ips.object_id = i.object_id AND ips.index_id = i.index_id
WHERE ips.avg_fragmentation_in_percent > 30
ORDER BY FragmentationPercent DESC;

-- Rebuild fragmented indexes
ALTER INDEX IX_Customers_City_State ON Customers REBUILD;
ALTER INDEX ALL ON Orders REBUILD WITH (ONLINE = ON); -- Online rebuild for availability

-- Reorganize indexes (less intensive)
ALTER INDEX IX_Orders_CustomerID ON Orders REORGANIZE;

-- Update statistics
UPDATE STATISTICS Customers WITH FULLSCAN;
UPDATE STATISTICS Orders;
EXEC sp_updatestats; -- Update all statistics

-- ==================== 4. QUERY OPTIMIZATION TECHNIQUES ====================

-- 4.1 Avoid SELECT *
SELECT * FROM Customers; -- Bad
SELECT CustomerID, FirstName, LastName, Email FROM Customers; -- Good

-- 4.2 Use WHERE clauses effectively
-- Inefficient
SELECT * FROM Orders WHERE YEAR(OrderDate) = 2024 AND MONTH(OrderDate) = 1;
-- Efficient
SELECT * FROM Orders WHERE OrderDate >= '2024-01-01' AND OrderDate < '2024-02-01';

-- 4.3 Proper JOIN usage
-- Multiple ways to join - choose the most efficient

-- INNER JOIN (most common)
SELECT 
    c.FirstName,
    c.LastName,
    o.OrderID,
    o.OrderDate,
    o.TotalAmount
FROM Customers c
INNER JOIN Orders o ON c.CustomerID = o.CustomerID
WHERE o.OrderDate >= DATEADD(MONTH, -3, GETDATE());

-- LEFT JOIN for optional relationships
SELECT 
    c.CustomerID,
    c.FirstName,
    c.LastName,
    COUNT(o.OrderID) AS OrderCount,
    SUM(o.TotalAmount) AS TotalSpent
FROM Customers c
LEFT JOIN Orders o ON c.CustomerID = o.CustomerID
    AND o.OrderDate >= DATEADD(YEAR, -1, GETDATE())
GROUP BY c.CustomerID, c.FirstName, c.LastName;

-- 4.4 Avoid functions on indexed columns in WHERE clause
-- Bad (can't use index on OrderDate)
SELECT * FROM Orders WHERE DATEPART(year, OrderDate) = 2024;
-- Good (can use index)
SELECT * FROM Orders WHERE OrderDate >= '2024-01-01' AND OrderDate < '2025-01-01';

-- 4.5 Use EXISTS instead of IN for subqueries
-- IN (can be inefficient)
SELECT * FROM Customers 
WHERE CustomerID IN (SELECT CustomerID FROM Orders WHERE TotalAmount > 1000);

-- EXISTS (often more efficient)
SELECT * FROM Customers c
WHERE EXISTS (
    SELECT 1 FROM Orders o 
    WHERE o.CustomerID = c.CustomerID AND o.TotalAmount > 1000
);

-- ==================== 5. EXECUTION PLAN ANALYSIS ====================

-- Analyze query execution plan
SET SHOWPLAN_XML ON;
GO

-- Sample queries to analyze
SELECT 
    c.CustomerID,
    c.FirstName,
    c.LastName,
    o.OrderID,
    o.OrderDate,
    od.ProductName,
    od.Quantity,
    od.UnitPrice
FROM Customers c
INNER JOIN Orders o ON c.CustomerID = o.CustomerID
INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
WHERE c.City = 'New York'
    AND o.OrderDate >= '2024-01-01'
    AND od.Quantity > 5
ORDER BY o.OrderDate DESC, c.LastName;

SET SHOWPLAN_XML OFF;
GO

-- ==================== 6. PERFORMANCE MONITORING ====================

-- Monitor current expensive queries
SELECT 
    r.session_id,
    r.status,
    r.command,
    r.cpu_time,
    r.total_elapsed_time,
    t.text AS QueryText,
    p.query_plan
FROM sys.dm_exec_requests r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
CROSS APPLY sys.dm_exec_query_plan(r.plan_handle) p
WHERE r.status NOT IN ('background', 'sleeping')
ORDER BY r.cpu_time DESC;

-- Find missing indexes
SELECT 
    migs.avg_total_user_cost * (migs.avg_user_impact / 100.0) * (migs.user_seeks + migs.user_scans) AS improvement_measure,
    'CREATE INDEX [IX_' + OBJECT_NAME(mid.object_id) + '_' + REPLACE(REPLACE(REPLACE(ISNULL(mid.equality_columns, ''), ', ', '_'), '[', ''), ']', '') + 
    CASE WHEN mid.equality_columns IS NOT NULL AND mid.inequality_columns IS NOT NULL THEN '_' ELSE '' END +
    REPLACE(REPLACE(REPLACE(ISNULL(mid.inequality_columns, ''), ', ', '_'), '[', ''), ']', '') + ']' +
    ' ON ' + mid.statement +
    ' (' + ISNULL(mid.equality_columns, '') +
    CASE WHEN mid.equality_columns IS NOT NULL AND mid.inequality_columns IS NOT NULL THEN ',' ELSE '' END +
    ISNULL(mid.inequality_columns, '') + ')' +
    ISNULL(' INCLUDE (' + mid.included_columns + ')', '') AS create_index_statement,
    migs.*,
    mid.database_id,
    mid.[object_id]
FROM sys.dm_db_missing_index_group_stats migs
INNER JOIN sys.dm_db_missing_index_groups mig ON migs.group_handle = mig.index_group_handle
INNER JOIN sys.dm_db_missing_index_details mid ON mig.index_handle = mid.index_handle
WHERE migs.avg_total_user_cost * (migs.avg_user_impact / 100.0) * (migs.user_seeks + migs.user_scans) > 10
ORDER BY improvement_measure DESC;

-- ==================== 7. QUERY HINTS AND FORCE OPTIONS ====================

-- Force specific index
SELECT * FROM Customers WITH (INDEX(IX_Customers_City_State))
WHERE City = 'New York' AND State = 'NY';

-- Force join order
SELECT * 
FROM Customers c
INNER LOOP JOIN Orders o ON c.CustomerID = o.CustomerID
OPTION (FORCE ORDER);

-- Use query hint for optimization
SELECT * FROM Orders
WHERE TotalAmount > 1000
OPTION (RECOMPILE, MAXDOP 4);

-- ==================== 8. TEMPORAL TABLES FOR PERFORMANCE ====================

-- Create temporal table for audit/history
CREATE TABLE ProductPriceHistory (
    ProductID INT NOT NULL,
    ProductName NVARCHAR(100) NOT NULL,
    OldPrice DECIMAL(18,2),
    NewPrice DECIMAL(18,2),
    ChangedBy NVARCHAR(100),
    ChangeDate DATETIME2 GENERATED ALWAYS AS ROW START,
    ValidTo DATETIME2 GENERATED ALWAYS AS ROW END,
    PERIOD FOR SYSTEM_TIME (ChangeDate, ValidTo),
    CONSTRAINT PK_ProductPriceHistory PRIMARY KEY (ProductID, ChangeDate)
) WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.ProductPriceHistory_Archive));

-- ==================== 9. PARTITIONING FOR LARGE TABLES ====================

-- Create partition function
CREATE PARTITION FUNCTION OrderDateRangePF (DATETIME)
AS RANGE RIGHT FOR VALUES (
    '2023-01-01',
    '2024-01-01',
    '2025-01-01'
);

-- Create partition scheme
CREATE PARTITION SCHEME OrderDateRangePS
AS PARTITION OrderDateRangePF
TO ([PRIMARY], [PRIMARY], [PRIMARY], [PRIMARY]);

-- Create partitioned table
CREATE TABLE Orders_Partitioned (
    OrderID INT IDENTITY(1,1),
    CustomerID INT,
    OrderDate DATETIME,
    TotalAmount DECIMAL(18,2),
    -- ... other columns
    CONSTRAINT PK_Orders_Partitioned PRIMARY KEY (OrderID, OrderDate)
) ON OrderDateRangePS(OrderDate);

-- ==================== 10. IN-MEMORY OLTP OPTIMIZATION ====================

-- Check if In-Memory OLTP is available
SELECT 
    SERVERPROPERTY('IsXTPSupported') AS IsXTPSupported,
    SERVERPROPERTY('IsSingleUser') AS IsSingleUser;

-- Create memory-optimized table
CREATE TABLE ShoppingCart (
    CartID INT IDENTITY(1,1) PRIMARY KEY NONCLUSTERED,
    CustomerID INT NOT NULL INDEX IX_CustomerID HASH (CustomerID) WITH (BUCKET_COUNT = 1000000),
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    AddedDate DATETIME2 NOT NULL,
    INDEX IX_AddedDate (AddedDate)
) WITH (MEMORY_OPTIMIZED = ON, DURABILITY = SCHEMA_AND_DATA);

-- ==================== 11. PERFORMANCE BEST PRACTICES ====================

-- 11.1 Use appropriate data types
-- Bad: Using NVARCHAR for numeric values
-- Good: Use INT, DECIMAL, etc.

-- 11.2 Normalize properly (but not over-normalize)
-- 11.3 Use stored procedures for complex operations
CREATE PROCEDURE GetCustomerOrders
    @CustomerID INT,
    @StartDate DATETIME,
    @EndDate DATETIME
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT 
        o.OrderID,
        o.OrderDate,
        o.TotalAmount,
        o.Status,
        COUNT(od.OrderDetailID) AS ItemCount,
        SUM(od.Quantity * od.UnitPrice) AS OrderSubtotal
    FROM Orders o
    INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
    WHERE o.CustomerID = @CustomerID
        AND o.OrderDate BETWEEN @StartDate AND @EndDate
    GROUP BY o.OrderID, o.OrderDate, o.TotalAmount, o.Status
    ORDER BY o.OrderDate DESC;
END;
GO

-- 11.4 Implement proper error handling
CREATE PROCEDURE UpdateOrderStatus
    @OrderID INT,
    @NewStatus VARCHAR(20),
    @UpdatedBy NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        
        -- Update order status
        UPDATE Orders 
        SET Status = @NewStatus,
            ModifiedDate = GETDATE()
        WHERE OrderID = @OrderID;
        
        -- Log the change
        INSERT INTO OrderStatusLog (OrderID, OldStatus, NewStatus, ChangedBy, ChangeDate)
        SELECT 
            @OrderID,
            Status,
            @NewStatus,
            @UpdatedBy,
            GETDATE()
        FROM Orders 
        WHERE OrderID = @OrderID;
        
        COMMIT TRANSACTION;
        
        SELECT 'Success' AS Result, 'Status updated successfully' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
            
        SELECT 'Error' AS Result, ERROR_MESSAGE() AS Message;
    END CATCH
END;
GO

-- ==================== 12. MONITORING AND ALERTING ====================

-- Create performance monitoring table
CREATE TABLE PerformanceLog (
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    LogDate DATETIME DEFAULT GETDATE(),
    QueryText NVARCHAR(MAX),
    ExecutionTimeMs INT,
    CPU_Time INT,
    LogicalReads INT,
    PhysicalReads INT,
    WaitTime INT,
    SPID INT,
    UserName NVARCHAR(100),
    ApplicationName NVARCHAR(100)
);

-- Create trigger to log slow queries
CREATE TRIGGER LogSlowQueries
ON ALL SERVER
FOR LOGON
AS
BEGIN
    IF EXISTS (
        SELECT 1 
        FROM sys.dm_exec_requests r
        WHERE r.session_id = @@SPID 
            AND r.total_elapsed_time > 5000 -- 5 seconds
    )
    BEGIN
        INSERT INTO PerformanceDemo.dbo.PerformanceLog (
            QueryText, ExecutionTimeMs, CPU_Time, LogicalReads, 
            PhysicalReads, WaitTime, SPID, UserName, ApplicationName
        )
        SELECT 
            t.text,
            r.total_elapsed_time,
            r.cpu_time,
            r.logical_reads,
            r.reads,
            r.wait_time,
            r.session_id,
            SUSER_NAME(),
            r.program_name
        FROM sys.dm_exec_requests r
        CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
        WHERE r.session_id = @@SPID;
    END
END;
GO

-- ==================== 13. CLEANUP ====================

-- Drop objects if needed
/*
DROP TRIGGER LogSlowQueries ON ALL SERVER;
DROP TABLE PerformanceLog;
DROP PROCEDURE GetCustomerOrders;
DROP PROCEDURE UpdateOrderStatus;
DROP TABLE ShoppingCart;
DROP TABLE Orders_Partitioned;
DROP TABLE ProductPriceHistory;
DROP TABLE OrderDetails;
DROP TABLE Orders;
DROP TABLE Products;
DROP TABLE Customers;
DROP DATABASE PerformanceDemo;
*/

-- Display optimization summary
PRINT '========================================';
PRINT 'SQL PERFORMANCE OPTIMIZATION SUMMARY';
PRINT '========================================';
PRINT '1. Use appropriate indexes (clustered, non-clustered, filtered)';
PRINT '2. Maintain indexes regularly (rebuild/reorganize)';
PRINT '3. Update statistics for query optimizer';
PRINT '4. Write efficient queries (avoid SELECT *, use proper JOINs)';
PRINT '5. Analyze execution plans for bottlenecks';
PRINT '6. Consider partitioning for large tables';
PRINT '7. Use In-Memory OLTP for high-throughput scenarios';
PRINT '8. Implement proper monitoring and alerting';
PRINT '9. Use stored procedures for complex operations';
PRINT '10. Regular performance testing and tuning';
PRINT '========================================';