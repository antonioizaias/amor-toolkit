SET NOCOUNT ON;

DECLARE @sql nvarchar(max);

SELECT @sql = STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    N'SELECT CONCAT(''registro|', t.[name], N'|'', ', pk.[expr], N', ''|'', ',
    ISNULL(N'LEFT(REPLACE(REPLACE(REPLACE(x.' + QUOTENAME(lb.[name]) + N', ''|'', ''/''), CHAR(13), '' ''), CHAR(10), '' ''), 60)', N''''''),
    N', ''|'', ', cs.[expr], N') FROM ', QUOTENAME(SCHEMA_NAME(t.[schema_id])), N'.', QUOTENAME(t.[name]), N' AS x;')), CHAR(10))
FROM sys.tables AS t
CROSS APPLY (
    SELECT STRING_AGG(CONVERT(nvarchar(max), CONCAT(N'CONVERT(nvarchar(100), x.', QUOTENAME(c.[name]), N')')), N', ''+'', ')
        WITHIN GROUP (ORDER BY ic.[key_ordinal]) AS [expr]
    FROM sys.indexes AS i
    INNER JOIN sys.index_columns AS ic ON ic.[object_id] = i.[object_id] AND ic.[index_id] = i.[index_id]
    INNER JOIN sys.columns AS c ON c.[object_id] = ic.[object_id] AND c.[column_id] = ic.[column_id]
    WHERE i.[object_id] = t.[object_id] AND i.[is_primary_key] = 1
) AS pk
OUTER APPLY (
    SELECT TOP (1) c.[name]
    FROM sys.columns AS c
    WHERE c.[object_id] = t.[object_id] AND c.[name] IN (N'Title', N'Name', N'Text', N'Item', N'ExerciseName')
    ORDER BY c.[column_id]
) AS lb
CROSS APPLY (
    SELECT STRING_AGG(CONVERT(nvarchar(max), CONCAT(N'''', c.[name],
        N'='', LEFT(CONVERT(varchar(64), HASHBYTES(''SHA2_256'', (SELECT x.', QUOTENAME(c.[name]),
        N' AS v FOR JSON PATH, INCLUDE_NULL_VALUES)), 2), 12), '';''')), N', ') WITHIN GROUP (ORDER BY c.[name]) AS [expr]
    FROM sys.columns AS c
    WHERE c.[object_id] = t.[object_id] AND c.[name] NOT IN (N'CreatedAt', N'UpdatedAt')
) AS cs
WHERE t.[is_ms_shipped] = 0 AND t.[name] NOT IN (N'__EFMigrationsHistory', N'RefreshTokens', N'PasswordResetCodes');

EXEC sys.sp_executesql @sql;
