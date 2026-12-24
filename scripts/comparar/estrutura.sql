-- Estrutura do banco em linhas de texto, para comparar dois bancos com diff (só leitura).
-- Cada linha começa com o tipo: banco, migration, coluna, indice, fk, check.
SET NOCOUNT ON;

SELECT CONCAT_WS('|', 'banco', 'compatibilidade', CAST(d.[compatibility_level] AS varchar(10)))
FROM sys.databases AS d
WHERE d.[name] = DB_NAME();

SELECT CONCAT_WS('|', 'banco', 'collation', CAST(DATABASEPROPERTYEX(DB_NAME(), 'Collation') AS nvarchar(128)) COLLATE DATABASE_DEFAULT);

SELECT CONCAT_WS('|', 'migration', [MigrationId])
FROM [__EFMigrationsHistory]
ORDER BY [MigrationId];

SELECT CONCAT_WS('|', 'coluna', t.[name] COLLATE DATABASE_DEFAULT, c.[name] COLLATE DATABASE_DEFAULT, ty.[name] COLLATE DATABASE_DEFAULT,
    CAST(c.[max_length] AS varchar(10)), CAST(c.[precision] AS varchar(10)), CAST(c.[scale] AS varchar(10)),
    IIF(c.[is_nullable] = 1, 'null', 'not null'),
    ISNULL(c.[collation_name] COLLATE DATABASE_DEFAULT, '-'),
    ISNULL(dc.[definition] COLLATE DATABASE_DEFAULT, '-'))
FROM sys.tables AS t
INNER JOIN sys.columns AS c ON c.[object_id] = t.[object_id]
INNER JOIN sys.types AS ty ON ty.[user_type_id] = c.[user_type_id]
LEFT JOIN sys.default_constraints AS dc ON dc.[parent_object_id] = c.[object_id] AND dc.[parent_column_id] = c.[column_id]
WHERE t.[is_ms_shipped] = 0
ORDER BY t.[name], c.[name];

SELECT CONCAT_WS('|', 'indice', t.[name] COLLATE DATABASE_DEFAULT, i.[name] COLLATE DATABASE_DEFAULT, i.[type_desc] COLLATE DATABASE_DEFAULT,
    IIF(i.[is_unique] = 1, 'unico', '-'),
    IIF(i.[is_primary_key] = 1, 'pk', '-'),
    (SELECT STRING_AGG(CONCAT(c.[name] COLLATE DATABASE_DEFAULT, IIF(ic.[is_descending_key] = 1, ' desc', '')), ',') WITHIN GROUP (ORDER BY ic.[key_ordinal])
        FROM sys.index_columns AS ic
        INNER JOIN sys.columns AS c ON c.[object_id] = ic.[object_id] AND c.[column_id] = ic.[column_id]
        WHERE ic.[object_id] = i.[object_id] AND ic.[index_id] = i.[index_id] AND ic.[is_included_column] = 0),
    ISNULL(i.[filter_definition] COLLATE DATABASE_DEFAULT, '-'))
FROM sys.indexes AS i
INNER JOIN sys.tables AS t ON t.[object_id] = i.[object_id]
WHERE t.[is_ms_shipped] = 0 AND i.[type] > 0
ORDER BY t.[name], i.[name];

SELECT CONCAT_WS('|', 'fk', OBJECT_NAME(fk.[parent_object_id]) COLLATE DATABASE_DEFAULT, fk.[name] COLLATE DATABASE_DEFAULT,
    (SELECT STRING_AGG(COL_NAME(fkc.[parent_object_id], fkc.[parent_column_id]) COLLATE DATABASE_DEFAULT, ',') WITHIN GROUP (ORDER BY fkc.[constraint_column_id])
        FROM sys.foreign_key_columns AS fkc WHERE fkc.[constraint_object_id] = fk.[object_id]),
    OBJECT_NAME(fk.[referenced_object_id]) COLLATE DATABASE_DEFAULT,
    (SELECT STRING_AGG(COL_NAME(fkc.[referenced_object_id], fkc.[referenced_column_id]) COLLATE DATABASE_DEFAULT, ',') WITHIN GROUP (ORDER BY fkc.[constraint_column_id])
        FROM sys.foreign_key_columns AS fkc WHERE fkc.[constraint_object_id] = fk.[object_id]),
    fk.[delete_referential_action_desc] COLLATE DATABASE_DEFAULT)
FROM sys.foreign_keys AS fk
ORDER BY OBJECT_NAME(fk.[parent_object_id]), fk.[name];

SELECT CONCAT_WS('|', 'check', OBJECT_NAME(c.[parent_object_id]) COLLATE DATABASE_DEFAULT, c.[name] COLLATE DATABASE_DEFAULT, c.[definition] COLLATE DATABASE_DEFAULT)
FROM sys.check_constraints AS c
ORDER BY OBJECT_NAME(c.[parent_object_id]), c.[name];
