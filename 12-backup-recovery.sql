-- ============================================================
-- SQL Database Recovery Procedures
-- Comprehensive disaster recovery, backup, and restore strategies
-- ============================================================

-- Check SQL Server version and edition
SELECT 
    SERVERPROPERTY('ProductVersion') AS ProductVersion,
    SERVERPROPERTY('ProductLevel') AS ProductLevel,
    SERVERPROPERTY('Edition') AS Edition,
    SERVERPROPERTY('EngineEdition') AS EngineEdition,
    SERVERPROPERTY('IsClustered') AS IsClustered;

-- ==================== 1. BACKUP STRATEGIES ====================

-- 1.1 Create backup directory (adjust path as needed)
EXEC xp_create_subdir 'C:\SQLBackups';
EXEC xp_create_subdir 'C:\SQLBackups\Full';
EXEC xp_create_subdir 'C:\SQLBackups\Diff';
EXEC xp_create_subdir 'C:\SQLBackups\Log';

-- 1.2 Full Database Backup
DECLARE @DatabaseName NVARCHAR(100) = 'YourDatabaseName';
DECLARE @BackupPath NVARCHAR(500) = 'C:\SQLBackups\Full\';
DECLARE @FileName NVARCHAR(500) = @BackupPath + @DatabaseName + '_Full_' + 
    REPLACE(REPLACE(REPLACE(CONVERT(VARCHAR, GETDATE(), 120), ':', ''), ' ', '_'), '-', '') + '.bak';

BACKUP DATABASE @DatabaseName
TO DISK = @FileName
WITH 
    COMPRESSION, -- Save space
    CHECKSUM, -- Verify backup integrity
    STATS = 5, -- Show progress every 5%
    INIT, -- Overwrite existing file
    MAXTRANSFERSIZE = 4194304, -- 4MB for better performance
    BUFFERCOUNT = 50; -- Increase buffer count

PRINT 'Full backup completed: ' + @FileName;

-- 1.3 Differential Backup
DECLARE @DiffFileName NVARCHAR(500) = 'C:\SQLBackups\Diff\' + @DatabaseName + '_Diff_' + 
    REPLACE(REPLACE(REPLACE(CONVERT(VARCHAR, GETDATE(), 120), ':', ''), ' ', '_'), '-', '') + '.bak';

BACKUP DATABASE @DatabaseName
TO DISK = @DiffFileName
WITH 
    DIFFERENTIAL,
    COMPRESSION,
    CHECKSUM,
    STATS = 5;

PRINT 'Differential backup completed: ' + @DiffFileName;

-- 1.4 Transaction Log Backup
DECLARE @LogFileName NVARCHAR(500) = 'C:\SQLBackups\Log\' + @DatabaseName + '_Log_' + 
    REPLACE(REPLACE(REPLACE(CONVERT(VARCHAR, GETDATE(), 120), ':', ''), ' ', '_'), '-', '') + '.trn';

BACKUP LOG @DatabaseName
TO DISK = @LogFileName
WITH 
    COMPRESSION,
    CHECKSUM,
    STATS = 5;

PRINT 'Transaction log backup completed: ' + @LogFileName;

-- ==================== 2. RESTORE PROCEDURES ====================

-- 2.1 Verify Backup Files
RESTORE VERIFYONLY 
FROM DISK = 'C:\SQLBackups\Full\YourDatabaseName_Full_20240101_120000.bak'
WITH CHECKSUM;

-- 2.2 Restore Full Backup (With Recovery)
RESTORE DATABASE YourDatabaseName
FROM DISK = 'C:\SQLBackups\Full\YourDatabaseName_Full_20240101_120000.bak'
WITH 
    REPLACE, -- Overwrite existing database
    RECOVERY, -- Bring database online
    STATS = 5,
    MOVE 'YourDatabaseName_Data' TO 'C:\SQLData\YourDatabaseName.mdf',
    MOVE 'YourDatabaseName_Log' TO 'C:\SQLLogs\YourDatabaseName.ldf';

-- 2.3 Restore Full + Differential (Point-in-Time Recovery)
-- Step 1: Restore Full with NORECOVERY
RESTORE DATABASE YourDatabaseName
FROM DISK = 'C:\SQLBackups\Full\YourDatabaseName_Full_20240101_120000.bak'
WITH 
    NORECOVERY, -- Leave in restoring state
    REPLACE,
    STATS = 5,
    MOVE 'YourDatabaseName_Data' TO 'C:\SQLData\YourDatabaseName.mdf',
    MOVE 'YourDatabaseName_Log' TO 'C:\SQLLogs\YourDatabaseName.ldf';

-- Step 2: Restore Differential
RESTORE DATABASE YourDatabaseName
FROM DISK = 'C:\SQLBackups\Diff\YourDatabaseName_Diff_20240101_180000.bak'
WITH 
    NORECOVERY,
    STATS = 5;

-- Step 3: Restore with RECOVERY
RESTORE DATABASE YourDatabaseName WITH RECOVERY;

-- 2.4 Point-in-Time Recovery (Using Transaction Logs)
RESTORE DATABASE YourDatabaseName
FROM DISK = 'C:\SQLBackups\Full\YourDatabaseName_Full_20240101_120000.bak'
WITH 
    NORECOVERY,
    REPLACE,
    MOVE 'YourDatabaseName_Data' TO 'C:\SQLData\YourDatabaseName.mdf',
    MOVE 'YourDatabaseName_Log' TO 'C:\SQLLogs\YourDatabaseName.ldf';

RESTORE LOG YourDatabaseName
FROM DISK = 'C:\SQLBackups\Log\YourDatabaseName_Log_20240101_130000.trn'
WITH NORECOVERY;

RESTORE LOG YourDatabaseName
FROM DISK = 'C:\SQLBackups\Log\YourDatabaseName_Log_20240101_140000.trn'
WITH NORECOVERY;

-- Restore to specific point in time
RESTORE LOG YourDatabaseName
FROM DISK = 'C:\SQLBackups\Log\YourDatabaseName_Log_20240101_150000.trn'
WITH 
    RECOVERY,
    STOPAT = '2024-01-01 14:30:00'; -- Recover to specific time

-- ==================== 3. DISASTER RECOVERY PROCEDURES ====================

-- 3.1 Database Corruption Detection
DBCC CHECKDB ('YourDatabaseName') WITH ALL_ERRORMSGS, NO_INFOMSGS;

-- Check for suspect pages
SELECT 
    database_id,
    file_id,
    page_id,
    event_type,
    error_count
FROM msdb.dbo.suspect_pages;

-- 3.2 Emergency Mode Recovery
-- Put database in emergency mode
ALTER DATABASE YourDatabaseName SET EMERGENCY;

-- Attempt repair
DBCC CHECKDB ('YourDatabaseName', REPAIR_ALLOW_DATA_LOSS) WITH ALL_ERRORMSGS;

-- Bring database online
ALTER DATABASE YourDatabaseName SET ONLINE;

-- 3.3 Rebuild Transaction Log (Last Resort)
-- Detach database
EXEC sp_detach_db @dbname = 'YourDatabaseName', @skipchecks = 'true';

-- Delete corrupt log file (Physically from OS)

-- Reattach with new log file
CREATE DATABASE YourDatabaseName ON 
    (FILENAME = 'C:\SQLData\YourDatabaseName.mdf')
FOR ATTACH_REBUILD_LOG;

-- ==================== 4. BACKUP MONITORING AND MAINTENANCE ====================

-- 4.1 Create Backup History Table
CREATE TABLE BackupHistory (
    BackupID INT IDENTITY(1,1) PRIMARY KEY,
    DatabaseName NVARCHAR(100) NOT NULL,
    BackupType VARCHAR(10) NOT NULL,
    BackupDate DATETIME NOT NULL,
    ExpiryDate DATETIME,
    BackupSizeMB DECIMAL(18,2),
    PhysicalDeviceName NVARCHAR(500),
    BackupStatus VARCHAR(20) DEFAULT 'Success',
    ErrorMessage NVARCHAR(MAX),
    CreatedDate DATETIME DEFAULT GETDATE()
);

-- 4.2 Monitor Backup Status
SELECT 
    bs.database_name,
    CASE bs.type 
        WHEN 'D' THEN 'Full'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Transaction Log'
        WHEN 'F' THEN 'File/Filegroup'
        WHEN 'G' THEN 'Differential file'
        WHEN 'P' THEN 'Partial'
        WHEN 'Q' THEN 'Differential partial'
        ELSE 'Other' 
    END AS BackupType,
    bs.backup_start_date,
    bs.backup_finish_date,
    DATEDIFF(SECOND, bs.backup_start_date, bs.backup_finish_date) AS DurationSeconds,
    CAST(bs.backup_size/1024/1024 AS DECIMAL(10,2)) AS BackupSizeMB,
    bmf.physical_device_name,
    bs.recovery_model,
    bs.is_password_protected,
    bs.is_damaged
FROM msdb.dbo.backupset bs
INNER JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE bs.database_name = DB_NAME()
ORDER BY bs.backup_start_date DESC;

-- 4.3 Check Backup Chain Integrity
SELECT 
    database_name,
    MIN(backup_start_date) AS FirstBackup,
    MAX(backup_start_date) AS LatestBackup,
    COUNT(*) AS TotalBackups,
    SUM(CASE WHEN type = 'D' THEN 1 ELSE 0 END) AS FullBackups,
    SUM(CASE WHEN type = 'I' THEN 1 ELSE 0 END) AS DifferentialBackups,
    SUM(CASE WHEN type = 'L' THEN 1 ELSE 0 END) AS LogBackups
FROM msdb.dbo.backupset
WHERE database_name = DB_NAME()
GROUP BY database_name;

-- ==================== 5. AUTOMATED BACKUP SOLUTION ====================

-- 5.1 Create Backup Stored Procedure
CREATE PROCEDURE sp_BackupDatabase
    @DatabaseName NVARCHAR(100),
    @BackupType VARCHAR(10) = 'FULL', -- FULL, DIFF, LOG
    @RetentionDays INT = 7
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @BackupPath NVARCHAR(500);
    DECLARE @FileName NVARCHAR(500);
    DECLARE @BackupDate VARCHAR(20) = REPLACE(REPLACE(REPLACE(CONVERT(VARCHAR, GETDATE(), 120), ':', ''), ' ', '_'), '-', '');
    DECLARE @ErrorMsg NVARCHAR(MAX);
    
    BEGIN TRY
        -- Determine backup path
        IF @BackupType = 'FULL'
            SET @BackupPath = 'C:\SQLBackups\Full\';
        ELSE IF @BackupType = 'DIFF'
            SET @BackupPath = 'C:\SQLBackups\Diff\';
        ELSE IF @BackupType = 'LOG'
            SET @BackupPath = 'C:\SQLBackups\Log\';
        ELSE
            THROW 50000, 'Invalid backup type. Use FULL, DIFF, or LOG.', 1;
        
        -- Generate filename
        SET @FileName = @BackupPath + @DatabaseName + '_' + @BackupType + '_' + @BackupDate + 
            CASE WHEN @BackupType = 'LOG' THEN '.trn' ELSE '.bak' END;
        
        -- Perform backup
        IF @BackupType = 'FULL'
        BEGIN
            BACKUP DATABASE @DatabaseName
            TO DISK = @FileName
            WITH COMPRESSION, CHECKSUM, STATS = 5;
        END
        ELSE IF @BackupType = 'DIFF'
        BEGIN
            BACKUP DATABASE @DatabaseName
            TO DISK = @FileName
            WITH DIFFERENTIAL, COMPRESSION, CHECKSUM, STATS = 5;
        END
        ELSE IF @BackupType = 'LOG'
        BEGIN
            BACKUP LOG @DatabaseName
            TO DISK = @FileName
            WITH COMPRESSION, CHECKSUM, STATS = 5;
        END
        
        -- Log backup success
        INSERT INTO BackupHistory (
            DatabaseName, BackupType, BackupDate, 
            ExpiryDate, BackupSizeMB, PhysicalDeviceName, BackupStatus
        )
        SELECT 
            @DatabaseName,
            @BackupType,
            GETDATE(),
            DATEADD(DAY, @RetentionDays, GETDATE()),
            CAST(bs.backup_size/1024/1024 AS DECIMAL(10,2)),
            @FileName,
            'Success'
        FROM msdb.dbo.backupset bs
        WHERE bs.database_name = @DatabaseName
            AND bs.backup_start_date = (SELECT MAX(backup_start_date) 
                                       FROM msdb.dbo.backupset 
                                       WHERE database_name = @DatabaseName);
        
        PRINT 'Backup completed successfully: ' + @FileName;
        
        -- Clean old backups
        EXEC sp_CleanupOldBackups @DatabaseName, @BackupType, @RetentionDays;
        
    END TRY
    BEGIN CATCH
        SET @ErrorMsg = ERROR_MESSAGE();
        
        -- Log backup failure
        INSERT INTO BackupHistory (
            DatabaseName, BackupType, BackupDate, 
            PhysicalDeviceName, BackupStatus, ErrorMessage
        )
        VALUES (
            @DatabaseName,
            @BackupType,
            GETDATE(),
            @FileName,
            'Failed',
            @ErrorMsg
        );
        
        THROW;
    END CATCH
END;
GO

-- 5.2 Create Cleanup Procedure
CREATE PROCEDURE sp_CleanupOldBackups
    @DatabaseName NVARCHAR(100),
    @BackupType VARCHAR(10),
    @RetentionDays INT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @OldBackups TABLE (PhysicalDeviceName NVARCHAR(500));
    
    -- Find old backup files
    INSERT INTO @OldBackups (PhysicalDeviceName)
    SELECT PhysicalDeviceName
    FROM BackupHistory
    WHERE DatabaseName = @DatabaseName
        AND BackupType = @BackupType
        AND BackupDate < DATEADD(DAY, -@RetentionDays, GETDATE())
        AND BackupStatus = 'Success';
    
    -- Delete from disk and history
    DECLARE @FileName NVARCHAR(500);
    DECLARE @SQL NVARCHAR(1000);
    
    DECLARE backup_cursor CURSOR FOR
    SELECT PhysicalDeviceName FROM @OldBackups;
    
    OPEN backup_cursor;
    FETCH NEXT FROM backup_cursor INTO @FileName;
    
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Delete file from disk
        EXEC master.dbo.xp_delete_file 0, @FileName;
        
        -- Remove from history
        DELETE FROM BackupHistory 
        WHERE PhysicalDeviceName = @FileName;
        
        PRINT 'Deleted old backup: ' + @FileName;
        
        FETCH NEXT FROM backup_cursor INTO @FileName;
    END
    
    CLOSE backup_cursor;
    DEALLOCATE backup_cursor;
END;
GO

-- ==================== 6. HIGH AVAILABILITY AND DISASTER RECOVERY ====================

-- 6.1 Check AlwaysOn Availability Groups Status
SELECT 
    ag.name AS AG_Name,
    ar.replica_server_name,
    ars.role_desc,
    ars.operational_state_desc,
    ars.connected_state_desc,
    ars.recovery_health_desc,
    ars.synchronization_health_desc
FROM sys.availability_groups ag
JOIN sys.availability_replicas ar ON ag.group_id = ar.group_id
JOIN sys.dm_hadr_availability_replica_states ars ON ar.replica_id = ars.replica_id;

-- 6.2 Check Database Mirroring Status
SELECT 
    DB_NAME(database_id) AS DatabaseName,
    mirroring_role_desc,
    mirroring_state_desc,
    mirroring_safety_level_desc,
    mirroring_partner_name,
    mirroring_witness_name
FROM sys.database_mirroring
WHERE mirroring_guid IS NOT NULL;

-- 6.3 Check Log Shipping Status
SELECT 
    primary_database,
    secondary_server,
    secondary_database,
    last_backup_file,
    last_backup_date,
    last_copied_file,
    last_copied_date,
    last_restored_file,
    last_restored_date
FROM msdb.dbo.log_shipping_monitor_primary
WHERE primary_database = DB_NAME();

-- ==================== 7. EMERGENCY RECOVERY SCRIPTS ====================

-- 7.1 Recover Orphaned Users (After Restore)
EXEC sp_change_users_login 'Report'; -- List orphaned users

EXEC sp_change_users_login 'Auto_Fix', 'UserName'; -- Auto fix single user

-- Fix all orphaned users
DECLARE @SQL NVARCHAR(MAX) = '';
SELECT @SQL = @SQL + 
    'EXEC sp_change_users_login ''Auto_Fix'', ''' + name + ''';' + CHAR(13)
FROM sys.database_principals
WHERE type IN ('S', 'U')
    AND name NOT IN ('dbo', 'guest', 'INFORMATION_SCHEMA', 'sys')
    AND sid IS NOT NULL
    AND sid NOT IN (SELECT sid FROM sys.server_principals);

EXEC sp_executesql @SQL;

-- 7.2 Reset Database Owner
ALTER AUTHORIZATION ON DATABASE::YourDatabaseName TO [sa];

-- 7.3 Rebuild System Databases (Emergency Only)
/*
-- Step 1: Stop SQL Server service
-- Step 2: Run from command prompt:
setup.exe /QUIET /ACTION=REBUILDDATABASE /INSTANCENAME=MSSQLSERVER /SQLSYSADMINACCOUNTS=administrator
-- Step 3: Restore master, msdb, and model databases from backup
*/

-- ==================== 8. RECOVERY TESTING PROCEDURE ====================

-- 8.1 Create Recovery Test Database
CREATE DATABASE RecoveryTest;
GO

USE RecoveryTest;
GO

-- Create test table
CREATE TABLE TestData (
    ID INT IDENTITY(1,1) PRIMARY KEY,
    DataValue NVARCHAR(100),
    CreatedDate DATETIME DEFAULT GETDATE(),
    ModifiedDate DATETIME DEFAULT GETDATE()
);

-- Insert test data
INSERT INTO TestData (DataValue)
SELECT 'Test Data ' + CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS VARCHAR)
FROM sys.all_columns;

-- 8.2 Perform Test Backup
EXEC sp_BackupDatabase 'RecoveryTest', 'FULL', 1;

-- 8.3 Simulate Disaster (Corrupt database)
ALTER DATABASE RecoveryTest SET OFFLINE WITH ROLLBACK IMMEDIATE;

-- Simulate file deletion from OS (Manually delete .mdf file)

-- 8.4 Perform Recovery
-- Attempt to bring database online (will fail)
ALTER DATABASE RecoveryTest SET ONLINE;

-- Restore from backup
RESTORE DATABASE RecoveryTest
FROM DISK = 'C:\SQLBackups\Full\RecoveryTest_FULL_*.bak'
WITH REPLACE, RECOVERY;

-- Verify recovery
SELECT COUNT(*) AS RowCount FROM RecoveryTest.dbo.TestData;

-- ==================== 9. RECOVERY DOCUMENTATION TEMPLATE ====================

/*
RECOVERY PROCEDURE DOCUMENTATION
================================

1. EMERGENCY CONTACTS
   - DBA Primary: [Name] - [Phone]
   - DBA Secondary: [Name] - [Phone]
   - System Admin: [Name] - [Phone]

2. CRITICAL DATABASES
   - Database: [Name]
     - Recovery Model: [Full/Bulk-Logged/Simple]
     - Backup Schedule: [Details]
     - RTO (Recovery Time Objective): [Time]
     - RPO (Recovery Point Objective): [Time]

3. RECOVERY STEPS
   Step 1: Assess the situation
   Step 2: Determine recovery method
   Step 3: Execute recovery procedure
   Step 4: Validate recovered data
   Step 5: Document the incident

4. BACKUP LOCATIONS
   - Full Backups: [Path]
   - Differential Backups: [Path]
   - Transaction Logs: [Path]

5. RESTORE COMMANDS
   [Include specific restore commands for each database]

6. POST-RECOVERY CHECKS
   - Verify database integrity
   - Check user permissions
   - Test application connectivity
   - Monitor performance
*/

-- ==================== 10. CLEANUP ====================

-- Drop test database
USE master;
GO
DROP DATABASE IF EXISTS RecoveryTest;
GO

-- Drop procedures
DROP PROCEDURE IF EXISTS sp_BackupDatabase;
DROP PROCEDURE IF EXISTS sp_CleanupOldBackups;
GO

-- Display recovery summary
PRINT '========================================';
PRINT 'SQL DATABASE RECOVERY SUMMARY';
PRINT '========================================';
PRINT '1. Always maintain current backups';
PRINT '2. Test recovery procedures regularly';
PRINT '3. Document recovery steps';
PRINT '4. Monitor backup success/failure';
PRINT '5. Implement appropriate retention policy';
PRINT '6. Consider High Availability solutions';
PRINT '7. Train staff on recovery procedures';
PRINT '8. Keep emergency contacts updated';
PRINT '========================================';