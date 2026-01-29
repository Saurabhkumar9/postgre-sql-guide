-- ============================================================
-- SQL Transactions and Locking
-- Comprehensive guide to transaction management, isolation levels, and locking mechanisms
-- ============================================================

-- Enable verbose output for demonstration
SET NOCOUNT ON;
PRINT '========================================';
PRINT 'TRANSACTIONS AND LOCKING DEMONSTRATION';
PRINT '========================================';
PRINT '';

-- ==================== 1. DATABASE SETUP ====================

-- Create demonstration database
USE master;
GO

IF DB_ID('LockingDemo') IS NOT NULL
BEGIN
    ALTER DATABASE LockingDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE LockingDemo;
END

CREATE DATABASE LockingDemo;
GO

USE LockingDemo;
GO

-- Create sample tables
CREATE TABLE BankAccounts (
    AccountID INT IDENTITY(1,1) PRIMARY KEY,
    AccountNumber VARCHAR(20) UNIQUE NOT NULL,
    AccountHolder NVARCHAR(100) NOT NULL,
    Balance DECIMAL(18,2) NOT NULL DEFAULT 0.00,
    OverdraftLimit DECIMAL(18,2) DEFAULT 0.00,
    IsActive BIT DEFAULT 1,
    CreatedDate DATETIME DEFAULT GETDATE(),
    ModifiedDate DATETIME DEFAULT GETDATE()
);

CREATE TABLE Transactions (
    TransactionID INT IDENTITY(1,1) PRIMARY KEY,
    FromAccountID INT NULL,
    ToAccountID INT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    TransactionType VARCHAR(20) NOT NULL,
    Description NVARCHAR(200),
    Status VARCHAR(20) DEFAULT 'Pending',
    CreatedDate DATETIME DEFAULT GETDATE(),
    CompletedDate DATETIME NULL,
    CONSTRAINT FK_Transactions_FromAccount FOREIGN KEY (FromAccountID) REFERENCES BankAccounts(AccountID),
    CONSTRAINT FK_Transactions_ToAccount FOREIGN KEY (ToAccountID) REFERENCES BankAccounts(AccountID),
    CONSTRAINT CHK_TransactionType CHECK (TransactionType IN ('Deposit', 'Withdrawal', 'Transfer', 'Interest')),
    CONSTRAINT CHK_Status CHECK (Status IN ('Pending', 'Completed', 'Failed', 'Reversed'))
);

CREATE TABLE TransactionLog (
    LogID BIGINT IDENTITY(1,1) PRIMARY KEY,
    TransactionID INT NULL,
    Operation VARCHAR(50) NOT NULL,
    Details NVARCHAR(MAX),
    LoggedBy VARCHAR(100) DEFAULT SUSER_NAME(),
    LogDate DATETIME DEFAULT GETDATE()
);

CREATE TABLE LockMonitor (
    MonitorID INT IDENTITY(1,1) PRIMARY KEY,
    SessionID INT NOT NULL,
    LockType VARCHAR(50),
    ResourceType VARCHAR(50),
    ResourceDescription VARCHAR(200),
    RequestMode VARCHAR(20),
    RequestStatus VARCHAR(20),
    StartTime DATETIME DEFAULT GETDATE(),
    EndTime DATETIME NULL,
    DurationMs AS DATEDIFF(MILLISECOND, StartTime, ISNULL(EndTime, GETDATE()))
);

-- Insert sample data
INSERT INTO BankAccounts (AccountNumber, AccountHolder, Balance, OverdraftLimit) VALUES
('ACC001', 'John Doe', 5000.00, 1000.00),
('ACC002', 'Jane Smith', 3000.00, 500.00),
('ACC003', 'Bob Johnson', 10000.00, 2000.00),
('ACC004', 'Alice Brown', 7500.00, 1500.00),
('ACC005', 'Charlie Wilson', 2500.00, 500.00);

-- Create indexes for better locking demonstration
CREATE INDEX IX_BankAccounts_Balance ON BankAccounts(Balance);
CREATE INDEX IX_Transactions_FromAccount ON Transactions(FromAccountID) INCLUDE (Amount, Status);
CREATE INDEX IX_Transactions_ToAccount ON Transactions(ToAccountID) INCLUDE (Amount, Status);

-- ==================== 2. BASIC TRANSACTIONS ====================

PRINT '2. BASIC TRANSACTIONS';
PRINT '---------------------';

-- 2.1 Simple Transaction
PRINT '2.1 Simple Transaction Example';
BEGIN TRANSACTION;
    UPDATE BankAccounts 
    SET Balance = Balance + 1000,
        ModifiedDate = GETDATE()
    WHERE AccountNumber = 'ACC001';
    
    INSERT INTO Transactions (FromAccountID, ToAccountID, Amount, TransactionType, Description, Status)
    VALUES (NULL, 1, 1000.00, 'Deposit', 'Initial deposit', 'Completed');
COMMIT TRANSACTION;
PRINT '✓ Simple transaction committed';

-- 2.2 Transaction with Error Handling
PRINT '';
PRINT '2.2 Transaction with Error Handling';

BEGIN TRY
    BEGIN TRANSACTION;
    
    -- Perform multiple operations
    UPDATE BankAccounts 
    SET Balance = Balance - 500
    WHERE AccountNumber = 'ACC001';
    
    IF @@ROWCOUNT = 0
        THROW 50001, 'Account not found', 1;
    
    UPDATE BankAccounts 
    SET Balance = Balance + 500
    WHERE AccountNumber = 'ACC002';
    
    -- Simulate an error
    -- Uncomment to test error handling:
    -- RAISERROR('Simulated error', 16, 1);
    
    INSERT INTO Transactions (FromAccountID, ToAccountID, Amount, TransactionType, Description, Status)
    VALUES (1, 2, 500.00, 'Transfer', 'Money transfer', 'Completed');
    
    COMMIT TRANSACTION;
    PRINT '✓ Transaction completed successfully';
    
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    
    PRINT '✗ Transaction rolled back due to error: ' + ERROR_MESSAGE();
    
    -- Log the error
    INSERT INTO TransactionLog (Operation, Details)
    VALUES ('Transaction Error', 
            'Error: ' + ERROR_MESSAGE() + 
            ' | Line: ' + CAST(ERROR_LINE() AS VARCHAR) +
            ' | Procedure: ' + ISNULL(ERROR_PROCEDURE(), 'N/A'));
END CATCH;

-- 2.3 Nested Transactions
PRINT '';
PRINT '2.3 Nested Transactions';

PRINT 'Transaction count before: ' + CAST(@@TRANCOUNT AS VARCHAR);
BEGIN TRANSACTION T1;
    PRINT 'Transaction count after T1: ' + CAST(@@TRANCOUNT AS VARCHAR);
    
    UPDATE BankAccounts SET Balance = Balance + 100 WHERE AccountNumber = 'ACC001';
    
    BEGIN TRANSACTION T2;
        PRINT 'Transaction count after T2: ' + CAST(@@TRANCOUNT AS VARCHAR);
        UPDATE BankAccounts SET Balance = Balance - 100 WHERE AccountNumber = 'ACC002';
    COMMIT TRANSACTION T2;
    PRINT 'Transaction count after T2 commit: ' + CAST(@@TRANCOUNT AS VARCHAR);
    
COMMIT TRANSACTION T1;
PRINT 'Transaction count after T1 commit: ' + CAST(@@TRANCOUNT AS VARCHAR);
PRINT 'Note: SQL Server doesn''t truly support nested transactions. COMMIT only works on outer transaction.';

-- ==================== 3. TRANSACTION ISOLATION LEVELS ====================

PRINT '';
PRINT '';
PRINT '3. TRANSACTION ISOLATION LEVELS';
PRINT '--------------------------------';

-- Create procedure to demonstrate isolation levels
CREATE PROCEDURE sp_DemoIsolationLevels
    @IsolationLevel VARCHAR(50),
    @Operation VARCHAR(50)
AS
BEGIN
    DECLARE @SQL NVARCHAR(MAX);
    
    SET @SQL = '
    SET TRANSACTION ISOLATION LEVEL ' + @IsolationLevel + ';
    BEGIN TRANSACTION;
    
    PRINT ''' + @IsolationLevel + ' - ' + @Operation + ' started'';
    
    -- Log start
    INSERT INTO LockMonitor (SessionID, LockType, ResourceType, ResourceDescription, RequestMode, RequestStatus)
    VALUES (@@SPID, ''' + @IsolationLevel + ''', ''Transaction'', ''' + @Operation + ''', ''Lock'', ''Granted'');
    
    -- Simulate operation delay
    WAITFOR DELAY ''00:00:03'';
    
    IF ''' + @Operation + ''' = ''Read''
    BEGIN
        SELECT * FROM BankAccounts WHERE AccountNumber = ''ACC001'';
    END
    ELSE IF ''' + @Operation + ''' = ''Update''
    BEGIN
        UPDATE BankAccounts 
        SET Balance = Balance + 100
        WHERE AccountNumber = ''ACC001'';
    END
    
    -- Log end
    UPDATE LockMonitor 
    SET EndTime = GETDATE()
    WHERE MonitorID = SCOPE_IDENTITY();
    
    COMMIT TRANSACTION;
    PRINT ''' + @IsolationLevel + ' - ' + @Operation + ' completed'';
    ';
    
    EXEC sp_executesql @SQL;
END;
GO

-- 3.1 READ UNCOMMITTED (Dirty Reads)
PRINT '3.1 READ UNCOMMITTED - Allows dirty reads';
-- Open two query windows and run these concurrently to see dirty reads

-- Window 1: Start transaction and update (don't commit yet)
BEGIN TRANSACTION;
    UPDATE BankAccounts 
    SET Balance = Balance + 1000
    WHERE AccountNumber = 'ACC001';
    
    -- Don't commit yet, leave transaction open
    PRINT 'Window 1: Updated balance but not committed yet';
    -- ROLLBACK; -- Run this later

-- Window 2: Read with READ UNCOMMITTED
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
BEGIN TRANSACTION;
    SELECT AccountNumber, Balance, 'Dirty Read' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- Now go back to Window 1 and rollback
-- ROLLBACK;

-- 3.2 READ COMMITTED (Default)
PRINT '';
PRINT '3.2 READ COMMITTED - Default isolation level';
PRINT 'Prevents dirty reads but allows non-repeatable reads';

-- Reset data
UPDATE BankAccounts SET Balance = 5000 WHERE AccountNumber = 'ACC001';

-- Window 1: Update balance
BEGIN TRANSACTION;
    UPDATE BankAccounts 
    SET Balance = Balance + 500
    WHERE AccountNumber = 'ACC001';
    
    WAITFOR DELAY '00:00:05'; -- Keep transaction open
    
    ROLLBACK; -- Or COMMIT

-- Window 2: Try to read (will be blocked until Window 1 completes)
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN TRANSACTION;
    SELECT AccountNumber, Balance, 'Read Committed' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
    
    WAITFOR DELAY '00:00:03';
    
    -- Second read might get different value (non-repeatable read)
    SELECT AccountNumber, Balance, 'Read Committed - Second Read' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- 3.3 REPEATABLE READ
PRINT '';
PRINT '3.3 REPEATABLE READ - Prevents non-repeatable reads';

-- Window 1: Start REPEATABLE READ transaction
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
BEGIN TRANSACTION;
    -- First read
    SELECT AccountNumber, Balance, 'Repeatable Read - First' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
    
    WAITFOR DELAY '00:00:05'; -- Hold locks
    
    -- Second read (will be same as first)
    SELECT AccountNumber, Balance, 'Repeatable Read - Second' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- Window 2: Try to update (will be blocked until Window 1 completes)
BEGIN TRANSACTION;
    UPDATE BankAccounts 
    SET Balance = Balance + 100
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- 3.4 SERIALIZABLE
PRINT '';
PRINT '3.4 SERIALIZABLE - Highest isolation, prevents phantom reads';

-- Create index for range queries
CREATE INDEX IX_BankAccounts_BalanceRange ON BankAccounts(Balance);

-- Window 1: Range query with SERIALIZABLE
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN TRANSACTION;
    SELECT AccountNumber, Balance, 'Serializable - Range Query' AS ReadType
    FROM BankAccounts 
    WHERE Balance BETWEEN 4000 AND 6000;
    
    WAITFOR DELAY '00:00:05';
    
    -- Query again (will see same rows)
    SELECT AccountNumber, Balance, 'Serializable - Second Query' AS ReadType
    FROM BankAccounts 
    WHERE Balance BETWEEN 4000 AND 6000;
COMMIT TRANSACTION;

-- Window 2: Try to insert a phantom row (will be blocked)
BEGIN TRANSACTION;
    INSERT INTO BankAccounts (AccountNumber, AccountHolder, Balance)
    VALUES ('ACC006', 'Phantom User', 5500.00);
COMMIT TRANSACTION;

-- 3.5 SNAPSHOT ISOLATION
PRINT '';
PRINT '3.5 SNAPSHOT ISOLATION - Row versioning';

-- Enable snapshot isolation at database level
ALTER DATABASE LockingDemo SET ALLOW_SNAPSHOT_ISOLATION ON;
ALTER DATABASE LockingDemo SET READ_COMMITTED_SNAPSHOT ON;

-- Window 1: Update with SNAPSHOT
SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
BEGIN TRANSACTION;
    SELECT AccountNumber, Balance, 'Snapshot - Before Update' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
    
    UPDATE BankAccounts 
    SET Balance = Balance + 200
    WHERE AccountNumber = 'ACC001';
    
    SELECT AccountNumber, Balance, 'Snapshot - After Update' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
    
    WAITFOR DELAY '00:00:05';
COMMIT TRANSACTION;

-- Window 2: Read with SNAPSHOT (will see old version)
SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
BEGIN TRANSACTION;
    SELECT AccountNumber, Balance, 'Snapshot - Concurrent Read' AS ReadType
    FROM BankAccounts 
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- ==================== 4. LOCKING MECHANISMS ====================

PRINT '';
PRINT '';
PRINT '4. LOCKING MECHANISMS';
PRINT '---------------------';

-- 4.1 View Current Locks
PRINT '4.1 View Current Locks';

SELECT 
    tl.request_session_id AS SessionID,
    db_name(tl.resource_database_id) AS DatabaseName,
    CASE tl.resource_type
        WHEN 'OBJECT' THEN OBJECT_NAME(tl.resource_associated_entity_id)
        WHEN 'DATABASE' THEN 'Database'
        WHEN 'FILE' THEN 'File'
        WHEN 'METADATA' THEN 'Metadata'
        WHEN 'APPLICATION' THEN 'Application'
        WHEN 'HOBT' THEN 'Heap or B-Tree'
        WHEN 'ALLOCATION_UNIT' THEN 'Allocation Unit'
        WHEN 'PAGE' THEN 'Page'
        WHEN 'KEY' THEN 'Key'
        WHEN 'EXTENT' THEN 'Extent'
        WHEN 'RID' THEN 'Row ID'
        ELSE tl.resource_type
    END AS ResourceType,
    tl.resource_description AS ResourceDescription,
    tl.request_mode AS LockType,
    tl.request_status AS LockStatus,
    wt.blocking_session_id AS BlockingSessionID,
    tl.request_owner_type AS OwnerType,
    es.program_name AS ProgramName,
    es.login_name AS LoginName,
    es.host_name AS HostName,
    tl.request_type AS RequestType
FROM sys.dm_tran_locks tl
LEFT JOIN sys.dm_os_waiting_tasks wt ON tl.lock_owner_address = wt.resource_address
LEFT JOIN sys.dm_exec_sessions es ON tl.request_session_id = es.session_id
WHERE tl.resource_database_id = DB_ID('LockingDemo')
    AND tl.request_session_id != @@SPID
ORDER BY tl.request_session_id, tl.resource_type;

-- 4.2 Lock Escalation Demonstration
PRINT '';
PRINT '4.2 Lock Escalation Demonstration';

-- Create table with many rows
CREATE TABLE LockEscalationDemo (
    ID INT IDENTITY(1,1) PRIMARY KEY,
    Data VARCHAR(100) DEFAULT 'Test Data',
    CreatedDate DATETIME DEFAULT GETDATE()
);

-- Insert many rows
DECLARE @i INT = 1;
WHILE @i <= 10000
BEGIN
    INSERT INTO LockEscalationDemo DEFAULT VALUES;
    SET @i = @i + 1;
END;

-- Monitor lock escalation
BEGIN TRANSACTION;
    -- This will start with row locks, then escalate to page/table lock
    UPDATE LockEscalationDemo 
    SET Data = 'Updated'
    WHERE ID <= 5000;
    
    -- Check locks (run in another window)
    -- SELECT * FROM sys.dm_tran_locks WHERE request_session_id = @@SPID;
    
ROLLBACK TRANSACTION;

-- 4.3 Deadlock Demonstration
PRINT '';
PRINT '4.3 Deadlock Demonstration';

-- Reset data
UPDATE BankAccounts SET Balance = 5000 WHERE AccountNumber = 'ACC001';
UPDATE BankAccounts SET Balance = 3000 WHERE AccountNumber = 'ACC002';

PRINT 'Open two query windows and run these concurrently:';
PRINT '';
PRINT '-- WINDOW 1 --';
PRINT 'BEGIN TRANSACTION;';
PRINT '    UPDATE BankAccounts SET Balance = Balance - 100 WHERE AccountNumber = ''ACC001'';';
PRINT '    WAITFOR DELAY ''00:00:03'';';
PRINT '    UPDATE BankAccounts SET Balance = Balance + 100 WHERE AccountNumber = ''ACC002'';';
PRINT 'COMMIT TRANSACTION;';
PRINT '';
PRINT '-- WINDOW 2 (Run immediately after Window 1) --';
PRINT 'BEGIN TRANSACTION;';
PRINT '    UPDATE BankAccounts SET Balance = Balance - 50 WHERE AccountNumber = ''ACC002'';';
PRINT '    WAITFOR DELAY ''00:00:03'';';
PRINT '    UPDATE BankAccounts SET Balance = Balance + 50 WHERE AccountNumber = ''ACC001'';';
PRINT 'COMMIT TRANSACTION;';
PRINT '';
PRINT 'One transaction will be chosen as deadlock victim.';

-- 4.4 Deadlock Prevention with Lock Hints
PRINT '';
PRINT '4.4 Deadlock Prevention with Lock Hints';

-- Method 1: Use UPDLOCK to serialize access
PRINT 'Method 1: UPDLOCK (Update Lock)';
BEGIN TRANSACTION;
    SELECT Balance 
    FROM BankAccounts WITH (UPDLOCK)
    WHERE AccountNumber = 'ACC001';
    
    -- Now other transactions can read but not update this row
    WAITFOR DELAY '00:00:03';
    
    UPDATE BankAccounts 
    SET Balance = Balance + 100
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- Method 2: Use TABLOCKX for exclusive table lock
PRINT '';
PRINT 'Method 2: TABLOCKX (Exclusive Table Lock)';
BEGIN TRANSACTION;
    SELECT COUNT(*) 
    FROM BankAccounts WITH (TABLOCKX);
    
    -- Whole table is locked exclusively
    WAITFOR DELAY '00:00:02';
    
    UPDATE BankAccounts 
    SET Balance = Balance + 1
    WHERE AccountNumber = 'ACC001';
COMMIT TRANSACTION;

-- Method 3: Use ROWLOCK to keep row-level locks
PRINT '';
PRINT 'Method 3: ROWLOCK (Row-Level Locks)';
BEGIN TRANSACTION;
    UPDATE BankAccounts WITH (ROWLOCK)
    SET Balance = Balance + 50
    WHERE AccountNumber IN ('ACC001', 'ACC002');
    
    -- Check locks (should be row-level)
    -- SELECT * FROM sys.dm_tran_locks WHERE request_session_id = @@SPID;
    
COMMIT TRANSACTION;

-- Method 4: Use READPAST to skip locked rows
PRINT '';
PRINT 'Method 4: READPAST (Skip Locked Rows)';

-- Window 1: Lock some rows
BEGIN TRANSACTION;
    UPDATE BankAccounts 
    SET Balance = Balance + 100
    WHERE AccountNumber = 'ACC001';
    
    -- Don't commit yet

-- Window 2: Use READPAST to skip locked rows
SELECT AccountNumber, Balance 
FROM BankAccounts WITH (READPAST)
WHERE AccountNumber IN ('ACC001', 'ACC002', 'ACC003');

-- Now commit Window 1
-- COMMIT;

-- ==================== 5. TRANSACTION PATTERNS ====================

PRINT '';
PRINT '';
PRINT '5. TRANSACTION PATTERNS';
PRINT '------------------------';

-- 5.1 Pessimistic Concurrency Control
PRINT '5.1 Pessimistic Concurrency Control';

CREATE PROCEDURE sp_TransferMoney_Pessimistic
    @FromAccount VARCHAR(20),
    @ToAccount VARCHAR(20),
    @Amount DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON; -- Auto rollback on error
    
    BEGIN TRANSACTION;
    
    BEGIN TRY
        -- Lock both accounts with UPDLOCK to prevent deadlocks
        DECLARE @FromBalance DECIMAL(18,2), @ToBalance DECIMAL(18,2);
        
        SELECT @FromBalance = Balance
        FROM BankAccounts WITH (UPDLOCK, ROWLOCK)
        WHERE AccountNumber = @FromAccount;
        
        IF @FromBalance IS NULL
            THROW 50001, 'From account not found', 1;
            
        IF @FromBalance - @Amount < 0
            THROW 50002, 'Insufficient funds', 1;
        
        SELECT @ToBalance = Balance
        FROM BankAccounts WITH (UPDLOCK, ROWLOCK)
        WHERE AccountNumber = @ToAccount;
        
        IF @ToBalance IS NULL
            THROW 50003, 'To account not found', 1;
        
        -- Perform updates
        UPDATE BankAccounts 
        SET Balance = Balance - @Amount,
            ModifiedDate = GETDATE()
        WHERE AccountNumber = @FromAccount;
        
        UPDATE BankAccounts 
        SET Balance = Balance + @Amount,
            ModifiedDate = GETDATE()
        WHERE AccountNumber = @ToAccount;
        
        -- Log transaction
        INSERT INTO Transactions (FromAccountID, ToAccountID, Amount, TransactionType, Description, Status, CompletedDate)
        SELECT 
            (SELECT AccountID FROM BankAccounts WHERE AccountNumber = @FromAccount),
            (SELECT AccountID FROM BankAccounts WHERE AccountNumber = @ToAccount),
            @Amount, 'Transfer', 'Money transfer', 'Completed', GETDATE();
        
        COMMIT TRANSACTION;
        
        SELECT 'Success' AS Status, 'Transfer completed' AS Message;
        
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
            
        -- Log error
        INSERT INTO TransactionLog (Operation, Details)
        VALUES ('Transfer Failed', ERROR_MESSAGE());
        
        SELECT 'Error' AS Status, ERROR_MESSAGE() AS Message;
        THROW;
    END CATCH
END;
GO

-- Test pessimistic transfer
PRINT 'Testing Pessimistic Transfer...';
EXEC sp_TransferMoney_Pessimistic 'ACC001', 'ACC002', 100.00;

-- 5.2 Optimistic Concurrency Control
PRINT '';
PRINT '5.2 Optimistic Concurrency Control';

ALTER TABLE BankAccounts ADD RowVersion ROWVERSION;

CREATE PROCEDURE sp_UpdateBalance_Optimistic
    @AccountNumber VARCHAR(20),
    @NewBalance DECIMAL(18,2),
    @OriginalRowVersion BINARY(8)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @UpdatedRows INT;
    
    UPDATE BankAccounts 
    SET Balance = @NewBalance,
        ModifiedDate = GETDATE()
    WHERE AccountNumber = @AccountNumber
        AND RowVersion = @OriginalRowVersion;
    
    SET @UpdatedRows = @@ROWCOUNT;
    
    IF @UpdatedRows = 0
    BEGIN
        -- Concurrency conflict occurred
        RAISERROR('Concurrency conflict: record was modified by another user', 16, 1);
        RETURN;
    END
    
    SELECT 'Success' AS Status, 'Balance updated' AS Message;
END;
GO

-- Test optimistic concurrency
PRINT 'Testing Optimistic Concurrency...';

DECLARE @OriginalVersion BINARY(8);
SELECT @OriginalVersion = RowVersion 
FROM BankAccounts 
WHERE AccountNumber = 'ACC001';

-- Simulate another user updating the same record
UPDATE BankAccounts 
SET Balance = Balance + 50
WHERE AccountNumber = 'ACC001';

-- Now try to update with old version (will fail)
BEGIN TRY
    EXEC sp_UpdateBalance_Optimistic 'ACC001', 6000.00, @OriginalVersion;
END TRY
BEGIN CATCH
    PRINT 'Optimistic concurrency error: ' + ERROR_MESSAGE();
END CATCH;

-- 5.3 Compensating Transaction Pattern
PRINT '';
PRINT '5.3 Compensating Transaction Pattern';

CREATE PROCEDURE sp_SagaTransfer
    @FromAccount VARCHAR(20),
    @ToAccount VARCHAR(20),
    @Amount DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @TransactionID INT;
    DECLARE @ErrorOccurred BIT = 0;
    
    -- Step 1: Reserve amount (debit from source)
    BEGIN TRY
        BEGIN TRANSACTION Step1;
        
        UPDATE BankAccounts 
        SET Balance = Balance - @Amount
        WHERE AccountNumber = @FromAccount
            AND Balance - @Amount >= 0;
        
        IF @@ROWCOUNT = 0
            THROW 50001, 'Insufficient funds or account not found', 1;
        
        -- Create pending transaction
        INSERT INTO Transactions (FromAccountID, ToAccountID, Amount, TransactionType, Description, Status)
        SELECT 
            f.AccountID,
            t.AccountID,
            @Amount,
            'Transfer',
            'Saga Transfer - Step 1',
            'Pending'
        FROM BankAccounts f
        CROSS JOIN BankAccounts t
        WHERE f.AccountNumber = @FromAccount
            AND t.AccountNumber = @ToAccount;
        
        SET @TransactionID = SCOPE_IDENTITY();
        
        COMMIT TRANSACTION Step1;
        PRINT 'Step 1: Amount reserved successfully';
        
    END TRY
    BEGIN CATCH
        SET @ErrorOccurred = 1;
        PRINT 'Step 1 failed: ' + ERROR_MESSAGE();
        RETURN;
    END CATCH
    
    -- Step 2: Credit to destination
    BEGIN TRY
        BEGIN TRANSACTION Step2;
        
        UPDATE BankAccounts 
        SET Balance = Balance + @Amount
        WHERE AccountNumber = @ToAccount;
        
        IF @@ROWCOUNT = 0
            THROW 50002, 'Destination account not found', 1;
        
        -- Update transaction status
        UPDATE Transactions 
        SET Status = 'Completed',
            CompletedDate = GETDATE()
        WHERE TransactionID = @TransactionID;
        
        COMMIT TRANSACTION Step2;
        PRINT 'Step 2: Amount credited successfully';
        
    END TRY
    BEGIN CATCH
        -- Compensate: Return money to source
        BEGIN TRY
            BEGIN TRANSACTION Compensate;
            
            UPDATE BankAccounts 
            SET Balance = Balance + @Amount
            WHERE AccountNumber = @FromAccount;
            
            UPDATE Transactions 
            SET Status = 'Failed',
                Description = 'Failed - Compensation applied'
            WHERE TransactionID = @TransactionID;
            
            COMMIT TRANSACTION Compensate;
            PRINT 'Compensation: Amount returned to source';
            
        END TRY
        BEGIN CATCH
            PRINT 'Compensation failed: ' + ERROR_MESSAGE();
            -- Critical error, manual intervention needed
        END CATCH
        
        PRINT 'Step 2 failed: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- Test Saga pattern
PRINT 'Testing Saga Pattern...';
EXEC sp_SagaTransfer 'ACC001', 'ACC002', 200.00;

-- ==================== 6. LOCK MONITORING AND TROUBLESHOOTING ====================

PRINT '';
PRINT '';
PRINT '6. LOCK MONITORING AND TROUBLESHOOTING';
PRINT '----------------------------------------';

-- 6.1 Blocking Chain Analysis
PRINT '6.1 Blocking Chain Analysis';

SELECT 
    blocking.session_id AS BlockingSessionID,
    blocked.session_id AS BlockedSessionID,
    blocking_text.text AS BlockingQuery,
    blocked_text.text AS BlockedQuery,
    blocking.wait_time AS BlockingWaitTime,
    blocked.wait_time AS BlockedWaitTime,
    blocking.last_wait_type AS BlockingWaitType,
    blocked.last_wait_type AS BlockedWaitType,
    blocking.open_transaction_count AS BlockingOpenTransactions,
    blocked.open_transaction_count AS BlockedOpenTransactions
FROM sys.dm_exec_requests blocked
INNER JOIN sys.dm_exec_requests blocking ON blocked.blocking_session_id = blocking.session_id
OUTER APPLY sys.dm_exec_sql_text(blocked.sql_handle) blocked_text
OUTER APPLY sys.dm_exec_sql_text(blocking.sql_handle) blocking_text
WHERE blocked.blocking_session_id > 0;

-- 6.2 Long Running Transactions
PRINT '';
PRINT '6.2 Long Running Transactions';

SELECT 
    tat.transaction_id,
    tat.name AS TransactionName,
    tat.transaction_begin_time,
    DATEDIFF(SECOND, tat.transaction_begin_time, GETDATE()) AS DurationSeconds,
    tst.session_id,
    es.login_name,
    es.host_name,
    es.program_name,
    CASE tat.transaction_type
        WHEN 1 THEN 'Read/Write'
        WHEN 2 THEN 'Read-Only'
        WHEN 3 THEN 'System'
        WHEN 4 THEN 'Distributed'
    END AS TransactionType,
    CASE tat.transaction_state
        WHEN 0 THEN 'Not Initialized'
        WHEN 1 THEN 'Initialized'
        WHEN 2 THEN 'Active'
        WHEN 3 THEN 'Ended'
        WHEN 4 THEN 'Committing'
        WHEN 5 THEN 'Prepared'
        WHEN 6 THEN 'Committed'
        WHEN 7 THEN 'Rolling Back'
        WHEN 8 THEN 'Rolled Back'
    END AS TransactionState
FROM sys.dm_tran_active_transactions tat
INNER JOIN sys.dm_tran_session_transactions tst ON tat.transaction_id = tst.transaction_id
INNER JOIN sys.dm_exec_sessions es ON tst.session_id = es.session_id
WHERE DATEDIFF(SECOND, tat.transaction_begin_time, GETDATE()) > 30 -- More than 30 seconds
ORDER BY DurationSeconds DESC;

-- 6.3 Lock Wait Statistics
PRINT '';
PRINT '6.3 Lock Wait Statistics';

SELECT 
    wait_type,
    waiting_tasks_count,
    wait_time_ms,
    max_wait_time_ms,
    signal_wait_time_ms,
    CAST(100.0 * wait_time_ms / SUM(wait_time_ms) OVER() AS DECIMAL(5,2)) AS PercentOfTotal
FROM sys.dm_os_wait_stats
WHERE wait_type LIKE 'LCK%'
    AND waiting_tasks_count > 0
ORDER BY wait_time_ms DESC;

-- 6.4 Deadlock Graph
PRINT '';
PRINT '6.4 Deadlock Graph Collection';

-- Enable trace flag to capture deadlock graphs
DBCC TRACEON (1222, -1); -- Writes deadlock graphs to error log
DBCC TRACEON (1204, -1); -- Another deadlock trace flag

-- Query deadlock graphs from system_health extended events
SELECT 
    CAST(event_data AS XML) AS DeadlockGraph,
    DATEADD(mi, DATEDIFF(mi, GETUTCDATE(), CURRENT_TIMESTAMP), 
           CAST(event_data.value('(event/@timestamp)[1]', 'datetime2') AS datetime2)) AS DeadlockDateTime
FROM sys.fn_xe_file_target_read_file(
    'system_health*.xel',
    'system_health*.xem',
    null,
    null)
WHERE event_data LIKE '%deadlock%';

-- 6.5 Kill Blocking Sessions
PRINT '';
PRINT '6.5 Emergency: Kill Blocking Sessions';

-- Find blocking sessions (for emergency only)
SELECT 
    'KILL ' + CAST(session_id AS VARCHAR) + ';' AS KillCommand,
    login_name,
    host_name,
    program_name,
    last_request_start_time,
    status
FROM sys.dm_exec_sessions
WHERE session_id IN (
    SELECT blocking_session_id 
    FROM sys.dm_exec_requests 
    WHERE blocking_session_id > 0
)
AND is_user_process = 1;

-- ==================== 7. BEST PRACTICES AND PERFORMANCE ====================

PRINT '';
PRINT '';
PRINT '7. BEST PRACTICES AND PERFORMANCE';
PRINT '----------------------------------';

-- 7.1 Transaction Best Practices
PRINT '7.1 Transaction Best Practices:';
PRINT '  1. Keep transactions as short as possible';
PRINT '  2. Access objects in the same order to prevent deadlocks';
PRINT '  3. Use appropriate isolation levels';
PRINT '  4. Handle errors properly with TRY-CATCH';
PRINT '  5. Avoid user interaction within transactions';
PRINT '  6. Use SET XACT_ABORT ON for automatic rollback';

-- 7.2 Locking Best Practices
PRINT '';
PRINT '7.2 Locking Best Practices:';
PRINT '  1. Use row-level locks when possible (ROWLOCK hint)';
PRINT '  2. Avoid lock escalation by limiting batch sizes';
PRINT '  3. Use READPAST for queue processing';
PRINT '  4. Consider snapshot isolation for read-heavy workloads';
PRINT '  5. Monitor lock waits and blocking regularly';

-- 7.3 Performance Demo: Locking Overhead
PRINT '';
PRINT '7.3 Performance Demo: Locking Overhead';

-- Create test table
CREATE TABLE PerformanceTest (
    ID INT IDENTITY(1,1) PRIMARY KEY,
    Data INT,
    Processed BIT DEFAULT 0
);

-- Insert test data
INSERT INTO PerformanceTest (Data)
SELECT TOP 10000 ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
FROM sys.all_objects;

-- Test 1: Without proper locking (can cause deadlocks)
PRINT 'Test 1: Without locking hints (risky for concurrent processing)';

-- Test 2: With UPDLOCK and READPAST (safe for concurrent processing)
PRINT 'Test 2: With UPDLOCK and READPAST (concurrency safe)';

DECLARE @BatchSize INT = 100;
DECLARE @ProcessedIDs TABLE (ID INT);

WHILE 1 = 1
BEGIN
    DELETE FROM @ProcessedIDs;
    
    -- Get batch of unprocessed records with proper locking
    INSERT INTO @ProcessedIDs (ID)
    SELECT TOP (@BatchSize) ID
    FROM PerformanceTest WITH (UPDLOCK, READPAST)
    WHERE Processed = 0
    ORDER BY ID;
    
    IF @@ROWCOUNT = 0
        BREAK;
    
    -- Process batch
    UPDATE PerformanceTest
    SET Processed = 1,
        Data = Data * 2
    WHERE ID IN (SELECT ID FROM @ProcessedIDs);
    
    -- Simulate processing time
    WAITFOR DELAY '00:00:00.001';
END

PRINT 'Processing completed with proper locking';

-- ==================== 8. REAL-WORLD SCENARIOS ====================

PRINT '';
PRINT '';
PRINT '8. REAL-WORLD SCENARIOS';
PRINT '------------------------';

-- 8.1 Banking Transaction with Retry Logic
PRINT '8.1 Banking Transaction with Retry Logic';

CREATE PROCEDURE sp_ProcessPayment_WithRetry
    @FromAccount VARCHAR(20),
    @ToAccount VARCHAR(20),
    @Amount DECIMAL(18,2),
    @MaxRetries INT = 3
AS
BEGIN
    DECLARE @RetryCount INT = 0;
    DECLARE @Success BIT = 0;
    DECLARE @ErrorMessage NVARCHAR(4000);
    
    WHILE @RetryCount < @MaxRetries AND @Success = 0
    BEGIN
        BEGIN TRY
            SET @RetryCount = @RetryCount + 1;
            PRINT 'Attempt ' + CAST(@RetryCount AS VARCHAR) + ' of ' + CAST(@MaxRetries AS VARCHAR);
            
            SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
            BEGIN TRANSACTION;
            
            -- Check and update with HOLDLOCK to prevent phantom reads
            DECLARE @FromBalance DECIMAL(18,2);
            
            SELECT @FromBalance = Balance
            FROM BankAccounts WITH (UPDLOCK, HOLDLOCK)
            WHERE AccountNumber = @FromAccount;
            
            IF @FromBalance IS NULL
                THROW 50001, 'Source account not found', 1;
                
            IF @FromBalance - @Amount < 0
                THROW 50002, 'Insufficient funds', 1;
            
            -- Process payment
            UPDATE BankAccounts 
            SET Balance = Balance - @Amount
            WHERE AccountNumber = @FromAccount;
            
            UPDATE BankAccounts 
            SET Balance = Balance + @Amount
            WHERE AccountNumber = @ToAccount;
            
            -- Log transaction
            INSERT INTO Transactions (FromAccountID, ToAccountID, Amount, TransactionType, Status)
            SELECT 
                f.AccountID,
                t.AccountID,
                @Amount,
                'Transfer',
                'Completed'
            FROM BankAccounts f, BankAccounts t
            WHERE f.AccountNumber = @FromAccount
                AND t.AccountNumber = @ToAccount;
            
            COMMIT TRANSACTION;
            SET @Success = 1;
            
            PRINT 'Payment processed successfully';
            
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0
                ROLLBACK TRANSACTION;
                
            SET @ErrorMessage = ERROR_MESSAGE();
            
            -- Check if retryable error (deadlock, timeout)
            IF ERROR_NUMBER() = 1205 -- Deadlock victim
                OR ERROR_NUMBER() = -2 -- Timeout
            BEGIN
                PRINT 'Retryable error: ' + @ErrorMessage;
                
                -- Exponential backoff
                DECLARE @Delay VARCHAR(8) = '00:00:' + 
                    RIGHT('0' + CAST(POWER(2, @RetryCount - 1) AS VARCHAR), 2);
                WAITFOR DELAY @Delay;
            END
            ELSE
            BEGIN
                -- Non-retryable error
                PRINT 'Non-retryable error: ' + @ErrorMessage;
                BREAK;
            END
        END CATCH
    END
    
    IF @Success = 0
    BEGIN
        -- Log final failure
        INSERT INTO TransactionLog (Operation, Details)
        VALUES ('Payment Failed After Retries', 
                'From: ' + @FromAccount + 
                ', To: ' + @ToAccount + 
                ', Amount: ' + CAST(@Amount AS VARCHAR) + 
                ', Error: ' + ISNULL(@ErrorMessage, 'Unknown'));
        
        THROW 50003, 'Payment failed after maximum retries', 1;
    END
END;
GO

-- Test retry logic
PRINT 'Testing payment with retry logic...';
BEGIN TRY
    EXEC sp_ProcessPayment_WithRetry 'ACC001', 'ACC002', 50.00, 3;
END TRY
BEGIN CATCH
    PRINT 'Final error: ' + ERROR_MESSAGE();
END CATCH

-- 8.2 Queue Processing with Locking
PRINT '';
PRINT '8.2 Queue Processing with Locking';

CREATE TABLE MessageQueue (
    MessageID BIGINT IDENTITY(1,1) PRIMARY KEY,
    MessageBody NVARCHAR(MAX) NOT NULL,
    Status VARCHAR(20) DEFAULT 'Pending',
    QueuedDate DATETIME DEFAULT GETDATE(),
    ProcessedDate DATETIME NULL,
    RetryCount INT DEFAULT 0,
    LastError NVARCHAR(MAX) NULL
);

CREATE INDEX IX_MessageQueue_Status ON MessageQueue(Status) INCLUDE (QueuedDate);

-- Enqueue messages
INSERT INTO MessageQueue (MessageBody) VALUES
('Message 1'), ('Message 2'), ('Message 3'), ('Message 4'), ('Message 5');

-- Dequeue procedure with proper locking
CREATE PROCEDURE sp_DequeueMessage
    @BatchSize INT = 1,
    @LockTimeout INT = 5 -- seconds
AS
BEGIN
    SET NOCOUNT ON;
    SET LOCK_TIMEOUT @LockTimeout * 1000; -- Convert to milliseconds
    
    DECLARE @MessageID BIGINT;
    DECLARE @MessageBody NVARCHAR(MAX);
    
    BEGIN TRY
        BEGIN TRANSACTION;
        
        -- Get message with UPDLOCK and READPAST
        SELECT TOP (@BatchSize) 
            @MessageID = MessageID,
            @MessageBody = MessageBody
        FROM MessageQueue WITH (UPDLOCK, READPAST, ROWLOCK)
        WHERE Status = 'Pending'
        ORDER BY QueuedDate;
        
        IF @MessageID IS NOT NULL
        BEGIN
            -- Update status
            UPDATE MessageQueue 
            SET Status = 'Processing',
                ProcessedDate = GETDATE()
            WHERE MessageID = @MessageID;
            
            COMMIT TRANSACTION;
            
            -- Return message
            SELECT @MessageID AS MessageID, @MessageBody AS MessageBody;
        END
        ELSE
        BEGIN
            COMMIT TRANSACTION;
            SELECT NULL AS MessageID, NULL AS MessageBody;
        END
        
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
            
        -- Handle lock timeout specifically
        IF ERROR_NUMBER() = 1222 -- Lock timeout
        BEGIN
            PRINT 'Lock timeout occurred';
            SELECT NULL AS MessageID, NULL AS MessageBody;
        END
        ELSE
            THROW;
    END CATCH
END;
GO

-- Test queue processing
PRINT 'Testing queue processing...';
EXEC sp_DequeueMessage 1, 5;

-- ==================== 9. CLEANUP ====================

PRINT '';
PRINT '';
PRINT '9. CLEANUP';
PRINT '----------';

-- Disable snapshot isolation
ALTER DATABASE LockingDemo SET ALLOW_SNAPSHOT_ISOLATION OFF;
ALTER DATABASE LockingDemo SET READ_COMMITTED_SNAPSHOT OFF;

-- Drop procedures
DROP PROCEDURE IF EXISTS sp_DemoIsolationLevels;
DROP PROCEDURE IF EXISTS sp_TransferMoney_Pessimistic;
DROP PROCEDURE IF EXISTS sp_UpdateBalance_Optimistic;
DROP PROCEDURE IF EXISTS sp_SagaTransfer;
DROP PROCEDURE IF EXISTS sp_ProcessPayment_WithRetry;
DROP PROCEDURE IF EXISTS sp_DequeueMessage;

-- Drop tables
DROP TABLE IF EXISTS LockMonitor;
DROP TABLE IF EXISTS TransactionLog;
DROP TABLE IF EXISTS Transactions;
DROP TABLE IF EXISTS BankAccounts;
DROP TABLE IF EXISTS LockEscalationDemo;
DROP TABLE IF EXISTS PerformanceTest;
DROP TABLE IF EXISTS MessageQueue;

-- Return to master
USE master;

-- Drop database
ALTER DATABASE LockingDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE LockingDemo;

PRINT 'Cleanup completed';

-- ==================== 10. SUMMARY AND KEY LEARNINGS ====================

PRINT '';
PRINT '';
PRINT '========================================';
PRINT 'TRANSACTIONS AND LOCKING SUMMARY';
PRINT '========================================';
PRINT '';
PRINT 'KEY LEARNINGS:';
PRINT '1. Transactions ensure ACID properties (Atomicity, Consistency, Isolation, Durability)';
PRINT '2. Isolation levels control visibility of uncommitted changes:';
PRINT '   - READ UNCOMMITTED: Dirty reads allowed';
PRINT '   - READ COMMITTED: Default, prevents dirty reads';
PRINT '   - REPEATABLE READ: Prevents non-repeatable reads';
PRINT '   - SERIALIZABLE: Prevents phantom reads';
PRINT '   - SNAPSHOT: Row versioning, no blocking reads';
PRINT '';
PRINT '3. Lock types:';
PRINT '   - Shared (S): For reading';
PRINT '   - Exclusive (X): For writing';
PRINT '   - Update (U): For potential update';
PRINT '   - Intent: Hierarchy locks';
PRINT '';
PRINT '4. Lock hints for control:';
PRINT '   - ROWLOCK: Row-level locks';
PRINT '   - PAGLOCK: Page-level locks';
PRINT '   - TABLOCK: Table lock';
PRINT '   - NOLOCK: Dirty reads (READ UNCOMMITTED)';
PRINT '   - UPDLOCK: Update locks to prevent deadlocks';
PRINT '   - READPAST: Skip locked rows';
PRINT '';
PRINT '5. Deadlock prevention:';
PRINT '   - Access objects in same order';
PRINT '   - Keep transactions short';
PRINT '   - Use appropriate isolation levels';
PRINT '   - Implement retry logic';
PRINT '';
PRINT '6. Monitoring tools:';
PRINT '   - sys.dm_tran_locks: Current locks';
PRINT '   - sys.dm_os_waiting_tasks: Blocking chains';
PRINT '   - sys.dm_tran_active_transactions: Active transactions';
PRINT '   - Deadlock graphs: For deadlock analysis';
PRINT '';
PRINT '7. Best practices:';
PRINT '   - Use SET XACT_ABORT ON for automatic rollback';
PRINT '   - Implement proper error handling (TRY-CATCH)';
PRINT '   - Monitor and tune lock escalation';
PRINT '   - Test with concurrent users';
PRINT '========================================';