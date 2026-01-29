-- ============================================================
-- SQL Security and Administration
-- Comprehensive security implementation, user management, and administration
-- ============================================================

-- Check current security context
SELECT 
    SUSER_NAME() AS LoginName,
    USER_NAME() AS UserName,
    ORIGINAL_LOGIN() AS OriginalLogin,
    HOST_NAME() AS HostName,
    APP_NAME() AS ApplicationName;

-- ==================== 1. SERVER-LEVEL SECURITY ====================

-- 1.1 Create Server Logins
-- Windows Authentication login
CREATE LOGIN [DOMAIN\Username] FROM WINDOWS;

-- SQL Authentication login with strong password
CREATE LOGIN [SqlUser] WITH PASSWORD = 'P@ssw0rd!2024' 
    MUST_CHANGE, -- Force password change on first login
    CHECK_EXPIRATION = ON,
    CHECK_POLICY = ON,
    DEFAULT_DATABASE = master;

-- Login from certificate
CREATE CERTIFICATE SqlCert WITH SUBJECT = 'SQL Server Certificate';
CREATE LOGIN [CertLogin] FROM CERTIFICATE SqlCert;

-- Login from asymmetric key
CREATE ASYMMETRIC KEY SqlAsymKey WITH ALGORITHM = RSA_2048;
CREATE LOGIN [KeyLogin] FROM ASYMMETRIC KEY SqlAsymKey;

-- 1.2 Modify Logins
-- Change password
ALTER LOGIN [SqlUser] WITH PASSWORD = 'NewP@ssw0rd!2024';

-- Enable/Disable login
ALTER LOGIN [SqlUser] DISABLE;
ALTER LOGIN [SqlUser] ENABLE;

-- Lock/unlock login
ALTER LOGIN [SqlUser] WITH CHECK_POLICY = OFF;
ALTER LOGIN [SqlUser] WITH CHECK_POLICY = ON;

-- 1.3 Server Roles
-- Add login to server roles
ALTER SERVER ROLE sysadmin ADD MEMBER [SqlUser];
ALTER SERVER ROLE securityadmin ADD MEMBER [DOMAIN\Username];
ALTER SERVER ROLE dbcreator ADD MEMBER [CertLogin];

-- Create custom server role
CREATE SERVER ROLE [Auditor];
GRANT VIEW SERVER STATE TO [Auditor];
GRANT VIEW ANY DATABASE TO [Auditor];
GRANT CONNECT SQL TO [Auditor];

-- 1.4 Server Permissions
-- Grant server-level permissions
GRANT ALTER ANY LOGIN TO [SqlUser];
GRANT VIEW SERVER STATE TO [SqlUser];
GRANT CREATE ANY DATABASE TO [DOMAIN\Username];

-- Deny server-level permissions
DENY SHUTDOWN TO [SqlUser];
DENY ALTER TRACE TO [CertLogin];

-- ==================== 2. DATABASE-LEVEL SECURITY ====================

USE YourDatabaseName;
GO

-- 2.1 Create Database Users
CREATE USER [DbUser] FOR LOGIN [SqlUser];
CREATE USER [WindowsUser] FOR LOGIN [DOMAIN\Username];
CREATE USER [AppUser] WITHOUT LOGIN; -- For application pool identity
CREATE USER [SchemaUser] WITH DEFAULT_SCHEMA = dbo;

-- 2.2 Database Roles
-- Add user to database roles
ALTER ROLE db_datareader ADD MEMBER [DbUser];
ALTER ROLE db_datawriter ADD MEMBER [WindowsUser];
ALTER ROLE db_ddladmin ADD MEMBER [AppUser];

-- Create custom database role
CREATE ROLE [DataAnalyst];
GRANT SELECT ON SCHEMA::dbo TO [DataAnalyst];
GRANT EXECUTE TO [DataAnalyst];

-- Application role (password-protected)
CREATE APPLICATION ROLE [AppRole] WITH DEFAULT_SCHEMA = dbo, 
    PASSWORD = 'AppR0leP@ss!2024';

-- 2.3 Schema Security
-- Create schema with authorization
CREATE SCHEMA [Sales] AUTHORIZATION [DbUser];
CREATE SCHEMA [HR] AUTHORIZATION [WindowsUser];

-- Grant schema permissions
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::Sales TO [DataAnalyst];
GRANT EXECUTE ON SCHEMA::dbo TO [AppUser];
DENY ALTER ON SCHEMA::HR TO [DbUser];

-- ==================== 3. OBJECT-LEVEL SECURITY ====================

-- 3.1 Table Permissions
-- Grant specific permissions on tables
GRANT SELECT ON dbo.Customers TO [DbUser];
GRANT INSERT, UPDATE ON dbo.Orders TO [WindowsUser];
GRANT DELETE ON dbo.Products TO [AppUser] WITH GRANT OPTION;

-- Column-level permissions
GRANT SELECT ON dbo.Employees(EmployeeID, FirstName, LastName, Department) TO [DataAnalyst];
DENY SELECT ON dbo.Employees(Salary, SSN) TO [DataAnalyst];

-- 3.2 Stored Procedure Permissions
GRANT EXECUTE ON dbo.GetCustomerOrders TO [DbUser];
GRANT EXECUTE ON dbo.UpdateInventory TO [WindowsUser];
DENY EXECUTE ON dbo.DeleteCustomer TO [AppUser];

-- 3.3 View Permissions
CREATE VIEW vw_ActiveCustomers AS
SELECT CustomerID, FirstName, LastName, Email, City
FROM dbo.Customers
WHERE IsActive = 1;

GRANT SELECT ON vw_ActiveCustomers TO PUBLIC; -- Accessible to all users

-- 3.4 Function Permissions
GRANT EXECUTE ON dbo.CalculateDiscount TO [DbUser];
GRANT REFERENCES ON dbo.ValidateEmail TO [WindowsUser];

-- ==================== 4. ENCRYPTION ====================

-- 4.1 Transparent Data Encryption (TDE)
-- Check if TDE is enabled
SELECT 
    db.name,
    db.is_encrypted,
    dek.encryption_state,
    dek.percent_complete,
    dek.key_algorithm,
    dek.key_length
FROM sys.databases db
LEFT JOIN sys.dm_database_encryption_keys dek ON db.database_id = dek.database_id
WHERE db.name = DB_NAME();

-- Enable TDE (requires master key and certificate in master database)
USE master;
GO

-- Create master key
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'M@sterKeyP@ss!2024';

-- Create certificate
CREATE CERTIFICATE TDECertificate WITH SUBJECT = 'TDE Certificate';

-- Backup certificate (CRITICAL!)
BACKUP CERTIFICATE TDECertificate
TO FILE = 'C:\SQLCerts\TDECertificate.cer'
WITH PRIVATE KEY (
    FILE = 'C:\SQLCerts\TDECertificate.pvk',
    ENCRYPTION BY PASSWORD = 'CertP@ss!2024'
);

-- Enable TDE on user database
USE YourDatabaseName;
GO

CREATE DATABASE ENCRYPTION KEY
WITH ALGORITHM = AES_256
ENCRYPTION BY SERVER CERTIFICATE TDECertificate;

ALTER DATABASE YourDatabaseName SET ENCRYPTION ON;

-- 4.2 Column-Level Encryption
-- Create symmetric key
CREATE SYMMETRIC KEY CreditCardKey
WITH ALGORITHM = AES_256
ENCRYPTION BY PASSWORD = 'KeyP@ss!2024';

-- Create table with encrypted column
CREATE TABLE CustomerCreditCards (
    CustomerID INT PRIMARY KEY,
    CardHolderName NVARCHAR(100),
    CardNumber VARBINARY(256), -- Encrypted
    ExpiryDate VARBINARY(256), -- Encrypted
    CVV VARBINARY(256) -- Encrypted
);

-- Encrypt data
OPEN SYMMETRIC KEY CreditCardKey DECRYPTION BY PASSWORD = 'KeyP@ss!2024';

INSERT INTO CustomerCreditCards (CustomerID, CardHolderName, CardNumber, ExpiryDate, CVV)
VALUES (
    1,
    'John Doe',
    EncryptByKey(Key_GUID('CreditCardKey'), '4111111111111111'),
    EncryptByKey(Key_GUID('CreditCardKey'), '12/2025'),
    EncryptByKey(Key_GUID('CreditCardKey'), '123')
);

CLOSE SYMMETRIC KEY CreditCardKey;

-- Decrypt data
OPEN SYMMETRIC KEY CreditCardKey DECRYPTION BY PASSWORD = 'KeyP@ss!2024';

SELECT 
    CustomerID,
    CardHolderName,
    CONVERT(NVARCHAR, DecryptByKey(CardNumber)) AS CardNumber,
    CONVERT(NVARCHAR, DecryptByKey(ExpiryDate)) AS ExpiryDate
FROM CustomerCreditCards;

CLOSE SYMMETRIC KEY CreditCardKey;

-- 4.3 Always Encrypted
-- Note: Always Encrypted requires application-level changes and specific driver support

-- ==================== 5. AUDITING AND COMPLIANCE ====================

-- 5.1 SQL Server Audit
-- Create server audit
CREATE SERVER AUDIT [SecurityAudit]
TO FILE (
    FILEPATH = 'C:\SQLAudit\',
    MAXSIZE = 1 GB,
    MAX_ROLLOVER_FILES = 10,
    RESERVE_DISK_SPACE = OFF
)
WITH (
    QUEUE_DELAY = 1000,
    ON_FAILURE = CONTINUE
);

ALTER SERVER AUDIT [SecurityAudit] WITH (STATE = ON);

-- Create server audit specification
CREATE SERVER AUDIT SPECIFICATION [ServerAuditSpec]
FOR SERVER AUDIT [SecurityAudit]
ADD (FAILED_LOGIN_GROUP),
ADD (SUCCESSFUL_LOGIN_GROUP),
ADD (LOGIN_CHANGE_PASSWORD_GROUP),
ADD (SERVER_ROLE_MEMBER_CHANGE_GROUP),
ADD (SERVER_PRINCIPAL_CHANGE_GROUP),
ADD (DATABASE_ROLE_MEMBER_CHANGE_GROUP),
ADD (AUDIT_CHANGE_GROUP)
WITH (STATE = ON);

-- Create database audit specification
CREATE DATABASE AUDIT SPECIFICATION [DatabaseAuditSpec]
FOR SERVER AUDIT [SecurityAudit]
ADD (SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo BY PUBLIC),
ADD (EXECUTE ON SCHEMA::dbo BY PUBLIC),
ADD (DATABASE_OBJECT_CHANGE_GROUP),
ADD (SCHEMA_OBJECT_CHANGE_GROUP)
WITH (STATE = ON);

-- 5.2 Custom Auditing
-- Create audit table
CREATE TABLE SecurityAuditLog (
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    AuditTime DATETIME DEFAULT GETDATE(),
    ServerName NVARCHAR(100) DEFAULT @@SERVERNAME,
    DatabaseName NVARCHAR(100) DEFAULT DB_NAME(),
    UserName NVARCHAR(100) DEFAULT SUSER_NAME(),
    HostName NVARCHAR(100) DEFAULT HOST_NAME(),
    ApplicationName NVARCHAR(100) DEFAULT APP_NAME(),
    ObjectName NVARCHAR(100),
    ActionType NVARCHAR(50),
    StatementText NVARCHAR(MAX),
    AdditionalInfo XML
);

-- Create audit triggers
CREATE TRIGGER trg_AuditTableChanges
ON DATABASE
FOR CREATE_TABLE, ALTER_TABLE, DROP_TABLE
AS
BEGIN
    SET NOCOUNT ON;
    
    INSERT INTO SecurityAuditLog (
        ObjectName, 
        ActionType, 
        StatementText,
        AdditionalInfo
    )
    SELECT 
        EVENTDATA().value('(/EVENT_INSTANCE/ObjectName)[1]', 'NVARCHAR(100)'),
        EVENTDATA().value('(/EVENT_INSTANCE/EventType)[1]', 'NVARCHAR(50)'),
        EVENTDATA().value('(/EVENT_INSTANCE/TSQLCommand/CommandText)[1]', 'NVARCHAR(MAX)'),
        EVENTDATA()
    FROM sys.dm_exec_sessions
    WHERE session_id = @@SPID;
END;
GO

-- 5.3 Login/Logout Auditing
CREATE TRIGGER trg_AuditLogins
ON ALL SERVER
FOR LOGON
AS
BEGIN
    DECLARE @LoginData XML = EVENTDATA();
    
    INSERT INTO YourDatabaseName.dbo.SecurityAuditLog (
        ActionType,
        StatementText,
        AdditionalInfo
    )
    VALUES (
        'LOGIN',
        @LoginData.value('(/EVENT_INSTANCE/LoginType)[1]', 'NVARCHAR(50)'),
        @LoginData
    );
END;
GO

-- ==================== 6. DATA MASKING ====================

-- 6.1 Dynamic Data Masking
-- Add data masking to existing columns
ALTER TABLE dbo.Customers
ALTER COLUMN Email ADD MASKED WITH (FUNCTION = 'email()');

ALTER TABLE dbo.Customers
ALTER COLUMN Phone ADD MASKED WITH (FUNCTION = 'partial(3, "XXX-XXXX", 2)');

ALTER TABLE dbo.Customers
ALTER COLUMN CreditCard ADD MASKED WITH (FUNCTION = 'partial(0, "XXXX-XXXX-XXXX-", 4)');

ALTER TABLE dbo.Employees
ALTER COLUMN Salary ADD MASKED WITH (FUNCTION = 'random(1000, 5000)');

-- Grant unmask permission
GRANT UNMASK TO [DbUser];
GRANT UNMASK TO [WindowsUser];

-- Revoke unmask permission
REVOKE UNMASK TO [DataAnalyst];

-- ==================== 7. ROW-LEVEL SECURITY ====================

-- 7.1 Create Security Predicates
-- Create predicate function
CREATE FUNCTION dbo.fn_SecurityPredicate(@CustomerID INT)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS AccessRight
    WHERE @CustomerID = CAST(SESSION_CONTEXT(N'CustomerID') AS INT)
        OR IS_MEMBER('db_owner') = 1
        OR IS_MEMBER('SalesManager') = 1;
GO

-- Create security policy
CREATE SECURITY POLICY CustomerSecurityPolicy
ADD FILTER PREDICATE dbo.fn_SecurityPredicate(CustomerID) ON dbo.Orders,
ADD BLOCK PREDICATE dbo.fn_SecurityPredicate(CustomerID) ON dbo.Orders AFTER INSERT;

-- Set session context
EXEC sp_set_session_context @key = N'CustomerID', @value = 123;

-- ==================== 8. VULNERABILITY ASSESSMENT ====================

-- 8.1 Check for Common Vulnerabilities
-- Check for weak passwords
SELECT 
    name AS LoginName,
    type_desc AS LoginType,
    is_disabled,
    create_date,
    modify_date
FROM sys.sql_logins
WHERE is_policy_checked = 0
    OR is_expiration_checked = 0;

-- Check for orphaned users
EXEC sp_change_users_login 'REPORT';

-- Check for excessive permissions
SELECT 
    pr.name AS PrincipalName,
    pr.type_desc AS PrincipalType,
    pe.permission_name,
    pe.state_desc,
    o.name AS ObjectName,
    o.type_desc AS ObjectType
FROM sys.database_permissions pe
JOIN sys.database_principals pr ON pe.grantee_principal_id = pr.principal_id
LEFT JOIN sys.objects o ON pe.major_id = o.object_id
WHERE pe.permission_name IN ('CONTROL', 'ALTER')
    AND pr.name NOT IN ('dbo', 'public', 'sys', 'INFORMATION_SCHEMA')
ORDER BY pr.name, o.name;

-- Check for unmasked sensitive data
SELECT 
    t.name AS TableName,
    c.name AS ColumnName,
    ty.name AS DataType
FROM sys.tables t
JOIN sys.columns c ON t.object_id = c.object_id
JOIN sys.types ty ON c.user_type_id = ty.user_type_id
WHERE c.name LIKE '%password%'
    OR c.name LIKE '%ssn%'
    OR c.name LIKE '%credit%card%'
    OR c.name LIKE '%social%security%'
    OR (ty.name IN ('varbinary', 'varchar', 'nvarchar') AND c.max_length > 100)
ORDER BY t.name, c.name;

-- ==================== 9. SECURITY MONITORING ====================

-- 9.1 Create Security Dashboard
CREATE VIEW vw_SecurityDashboard AS
SELECT 
    'Server Logins' AS Category,
    COUNT(*) AS Count,
    SUM(CASE WHEN is_disabled = 1 THEN 1 ELSE 0 END) AS Disabled,
    GETDATE() AS AsOfDate
FROM sys.server_principals
WHERE type IN ('S', 'U', 'G')

UNION ALL

SELECT 
    'Database Users' AS Category,
    COUNT(*) AS Count,
    SUM(CASE WHEN authentication_type = 0 THEN 1 ELSE 0 END) AS WithoutLogin,
    GETDATE() AS AsOfDate
FROM sys.database_principals
WHERE type IN ('S', 'U', 'G')

UNION ALL

SELECT 
    'Failed Logins (Last 24h)' AS Category,
    COUNT(*) AS Count,
    0 AS Disabled,
    GETDATE() AS AsOfDate
FROM sys.dm_exec_sessions
WHERE login_time > DATEADD(HOUR, -24, GETDATE())
    AND status = 'sleeping'
    AND program_name LIKE '%Failed%';

-- 9.2 Monitor Permission Changes
CREATE TABLE PermissionChangeLog (
    ChangeID INT IDENTITY(1,1) PRIMARY KEY,
    ChangeTime DATETIME DEFAULT GETDATE(),
    ChangeType VARCHAR(20),
    PrincipalName NVARCHAR(100),
    PermissionName NVARCHAR(100),
    ObjectName NVARCHAR(100),
    ChangedBy NVARCHAR(100) DEFAULT SUSER_NAME(),
    Details XML
);

CREATE TRIGGER trg_LogPermissionChanges
ON DATABASE
FOR GRANT_DATABASE, DENY_DATABASE, REVOKE_DATABASE,
    GRANT_OBJECT, DENY_OBJECT, REVOKE_OBJECT
AS
BEGIN
    DECLARE @EventData XML = EVENTDATA();
    
    INSERT INTO PermissionChangeLog (
        ChangeType,
        PrincipalName,
        PermissionName,
        ObjectName,
        Details
    )
    SELECT 
        @EventData.value('(/EVENT_INSTANCE/EventType)[1]', 'NVARCHAR(50)'),
        @EventData.value('(/EVENT_INSTANCE/Grantees)[1]', 'NVARCHAR(100)'),
        @EventData.value('(/EVENT_INSTANCE/Permissions)[1]', 'NVARCHAR(100)'),
        @EventData.value('(/EVENT_INSTANCE/ObjectName)[1]', 'NVARCHAR(100)'),
        @EventData;
END;
GO

-- ==================== 10. SECURITY BEST PRACTICES ====================

-- 10.1 Security Checklist Stored Procedure
CREATE PROCEDURE sp_SecurityChecklist
AS
BEGIN
    SET NOCOUNT ON;
    
    PRINT '========================================';
    PRINT 'SQL SERVER SECURITY CHECKLIST';
    PRINT '========================================';
    PRINT '';
    
    -- Check 1: SA account status
    DECLARE @SADisabled BIT;
    SELECT @SADisabled = is_disabled 
    FROM sys.sql_logins 
    WHERE name = 'sa';
    
    IF @SADisabled = 1
        PRINT '✓ SA account is disabled (Good)';
    ELSE
        PRINT '⚠ SA account is enabled (Consider disabling)';
    
    -- Check 2: SQL Authentication mode
    DECLARE @AuthMode INT;
    SELECT @AuthMode = CAST(value AS INT)
    FROM sys.configurations
    WHERE name = 'authentication mode';
    
    IF @AuthMode = 2
        PRINT '✓ Mixed authentication mode (SQL + Windows)';
    ELSE
        PRINT '⚠ Windows authentication only mode';
    
    -- Check 3: Password policies
    DECLARE @WeakPasswords INT;
    SELECT @WeakPasswords = COUNT(*)
    FROM sys.sql_logins
    WHERE is_policy_checked = 0 OR is_expiration_checked = 0;
    
    IF @WeakPasswords = 0
        PRINT '✓ All SQL logins have password policies enforced';
    ELSE
        PRINT '⚠ ' + CAST(@WeakPasswords AS VARCHAR) + ' logins without password policies';
    
    -- Check 4: Guest account access
    DECLARE @GuestAccess INT;
    SELECT @GuestAccess = COUNT(*)
    FROM sys.database_permissions
    WHERE grantee_principal_id = DATABASE_PRINCIPAL_ID('guest')
        AND state_desc = 'GRANT';
    
    IF @GuestAccess = 0
        PRINT '✓ Guest account has no permissions (Good)';
    ELSE
        PRINT '⚠ Guest account has ' + CAST(@GuestAccess AS VARCHAR) + ' permissions (Consider revoking)';
    
    -- Check 5: Public role permissions
    DECLARE @PublicPermissions INT;
    SELECT @PublicPermissions = COUNT(*)
    FROM sys.database_permissions
    WHERE grantee_principal_id = DATABASE_PRINCIPAL_ID('public')
        AND permission_name NOT IN ('CONNECT', 'VIEW DEFINITION');
    
    IF @PublicPermissions = 0
        PRINT '✓ Public role has minimal permissions (Good)';
    ELSE
        PRINT '⚠ Public role has ' + CAST(@PublicPermissions AS VARCHAR) + ' additional permissions';
    
    PRINT '';
    PRINT '========================================';
    PRINT 'RECOMMENDATIONS:';
    PRINT '1. Disable SA account if not needed';
    PRINT '2. Enforce password policies for all SQL logins';
    PRINT '3. Remove guest account permissions';
    PRINT '4. Limit public role permissions';
    PRINT '5. Enable auditing for critical operations';
    PRINT '6. Implement data masking for sensitive data';
    PRINT '7. Regularly review user permissions';
    PRINT '8. Keep SQL Server patched and updated';
    PRINT '========================================';
END;
GO

-- Execute security checklist
EXEC sp_SecurityChecklist;

-- ==================== 11. SECURITY ADMINISTRATION TASKS ====================

-- 11.1 User Access Review
CREATE PROCEDURE sp_ReviewUserAccess
    @UserName NVARCHAR(100) = NULL
AS
BEGIN
    SELECT 
        dp.name AS UserName,
        dp.type_desc AS UserType,
        r.name AS RoleName,
        o.name AS ObjectName,
        o.type_desc AS ObjectType,
        perm.permission_name,
        perm.state_desc
    FROM sys.database_principals dp
    LEFT JOIN sys.database_role_members rm ON dp.principal_id = rm.member_principal_id
    LEFT JOIN sys.database_principals r ON rm.role_principal_id = r.principal_id
    LEFT JOIN sys.database_permissions perm ON dp.principal_id = perm.grantee_principal_id
    LEFT JOIN sys.objects o ON perm.major_id = o.object_id
    WHERE dp.name = ISNULL(@UserName, dp.name)
        AND dp.name NOT IN ('dbo', 'guest', 'sys', 'INFORMATION_SCHEMA')
    ORDER BY dp.name, r.name, o.name;
END;
GO

-- 11.2 Permission Cleanup
CREATE PROCEDURE sp_CleanupPermissions
    @DryRun BIT = 1  -- Set to 0 to actually execute
AS
BEGIN
    DECLARE @SQL NVARCHAR(MAX) = '';
    
    -- Find and potentially remove excessive permissions
    SELECT @SQL = @SQL + 
        'REVOKE ' + perm.permission_name + ' ON ' + 
        CASE 
            WHEN perm.class = 0 THEN 'DATABASE::[' + DB_NAME() + ']'
            WHEN perm.class = 1 THEN 'OBJECT::[' + SCHEMA_NAME(o.schema_id) + '].[' + o.name + ']'
            WHEN perm.class = 3 THEN 'SCHEMA::[' + s.name + ']'
        END + 
        ' FROM [' + dp.name + '];' + CHAR(13)
    FROM sys.database_permissions perm
    JOIN sys.database_principals dp ON perm.grantee_principal_id = dp.principal_id
    LEFT JOIN sys.objects o ON perm.major_id = o.object_id AND perm.class = 1
    LEFT JOIN sys.schemas s ON perm.major_id = s.schema_id AND perm.class = 3
    WHERE dp.name NOT IN ('dbo', 'public', 'sys', 'INFORMATION_SCHEMA')
        AND perm.permission_name IN ('CONTROL', 'ALTER', 'TAKE OWNERSHIP')
        AND dp.name NOT LIKE 'db_%'  -- Exclude database roles
    
    IF @DryRun = 1
    BEGIN
        PRINT 'DRY RUN - No changes will be made:';
        PRINT @SQL;
    END
    ELSE
    BEGIN
        EXEC sp_executesql @SQL;
        PRINT 'Permissions cleanup completed.';
    END
END;
GO

-- ==================== 12. CLEANUP ====================

-- Drop security objects (if needed)
/*
DROP PROCEDURE sp_SecurityChecklist;
DROP PROCEDURE sp_ReviewUserAccess;
DROP PROCEDURE sp_CleanupPermissions;
DROP VIEW vw_SecurityDashboard;
DROP TABLE PermissionChangeLog;
DROP TABLE SecurityAuditLog;
DROP TRIGGER trg_LogPermissionChanges ON DATABASE;
DROP TRIGGER trg_AuditTableChanges ON DATABASE;
DROP TRIGGER trg_AuditLogins ON ALL SERVER;
DROP SECURITY POLICY CustomerSecurityPolicy;
DROP FUNCTION dbo.fn_SecurityPredicate;
DROP SYMMETRIC KEY CreditCardKey;
DROP TABLE CustomerCreditCards;
DROP DATABASE ENCRYPTION KEY;
DROP CERTIFICATE TDECertificate;
DROP MASTER KEY;
*/

-- Display security administration summary
PRINT '========================================';
PRINT 'SQL SECURITY ADMINISTRATION SUMMARY';
PRINT '========================================';
PRINT '1. Implement Principle of Least Privilege';
PRINT '2. Use Windows Authentication when possible';
PRINT '3. Enforce strong password policies';
PRINT '4. Regularly review user permissions';
PRINT '5. Enable auditing for compliance';
PRINT '6. Implement data encryption (TDE, Column-level)';
PRINT '7. Use data masking for sensitive information';
PRINT '8. Implement row-level security when needed';
PRINT '9. Keep security patches updated';
PRINT '10. Train staff on security best practices';
PRINT '========================================';