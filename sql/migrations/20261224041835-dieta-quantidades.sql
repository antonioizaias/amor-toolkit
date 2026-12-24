SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    ALTER TABLE [DietSubstitutions] ADD [AmountUnit] varchar(20) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    ALTER TABLE [DietSubstitutions] ADD [AmountValue] decimal(7,2) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    ALTER TABLE [DietMealItems] ADD [AmountUnit] varchar(20) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    ALTER TABLE [DietMealItems] ADD [AmountValue] decimal(7,2) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    EXEC(N'SET XACT_ABORT ON;

    UPDATE d
    SET d.[AmountValue] = n.[Value],
        d.[AmountUnit] = u.[Unit]
    FROM [DietMealItems] AS d
    CROSS APPLY (SELECT CONCAT('' '', d.[Quantity], '' '') AS [Text]) AS q
    CROSS APPLY (SELECT CASE
        WHEN CHARINDEX('' g '', q.[Text]) > 1 THEN ''Gram''
        WHEN CHARINDEX('' ml '', q.[Text]) > 1 THEN ''Milliliter''
        WHEN q.[Text] LIKE ''% un %'' OR q.[Text] LIKE ''% fatia%'' THEN ''Unit''
        END AS [Unit]) AS u
    CROSS APPLY (SELECT CASE u.[Unit]
        WHEN ''Gram'' THEN LEFT(q.[Text], CHARINDEX('' g '', q.[Text]) - 1)
        WHEN ''Milliliter'' THEN LEFT(q.[Text], CHARINDEX('' ml '', q.[Text]) - 1)
        WHEN ''Unit'' THEN LEFT(q.[Text], CHARINDEX('' '', q.[Text], 2) - 1)
        END AS [Text]) AS h
    CROSS APPLY (SELECT TRY_CONVERT(
        decimal(7, 2),
        REPLACE(RIGHT(h.[Text], CHARINDEX('' '', REVERSE(h.[Text])) - 1), '','', ''.'')) AS [Value]) AS n
    WHERE n.[Value] > 0;');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    EXEC(N'SET XACT_ABORT ON;

    UPDATE d
    SET d.[AmountValue] = n.[Value],
        d.[AmountUnit] = u.[Unit]
    FROM [DietSubstitutions] AS d
    CROSS APPLY (SELECT CONCAT('' '', d.[Quantity], '' '') AS [Text]) AS q
    CROSS APPLY (SELECT CASE
        WHEN CHARINDEX('' g '', q.[Text]) > 1 THEN ''Gram''
        WHEN CHARINDEX('' ml '', q.[Text]) > 1 THEN ''Milliliter''
        WHEN q.[Text] LIKE ''% un %'' OR q.[Text] LIKE ''% fatia%'' THEN ''Unit''
        END AS [Unit]) AS u
    CROSS APPLY (SELECT CASE u.[Unit]
        WHEN ''Gram'' THEN LEFT(q.[Text], CHARINDEX('' g '', q.[Text]) - 1)
        WHEN ''Milliliter'' THEN LEFT(q.[Text], CHARINDEX('' ml '', q.[Text]) - 1)
        WHEN ''Unit'' THEN LEFT(q.[Text], CHARINDEX('' '', q.[Text], 2) - 1)
        END AS [Text]) AS h
    CROSS APPLY (SELECT TRY_CONVERT(
        decimal(7, 2),
        REPLACE(RIGHT(h.[Text], CHARINDEX('' '', REVERSE(h.[Text])) - 1), '','', ''.'')) AS [Value]) AS n
    WHERE n.[Value] > 0;');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    EXEC(N'ALTER TABLE [DietSubstitutions] ADD CONSTRAINT [CK_DietSubstitutions_Amount] CHECK (([AmountValue] IS NULL AND [AmountUnit] IS NULL) OR ([AmountValue] IS NOT NULL AND [AmountValue] > 0 AND [AmountUnit] IS NOT NULL))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    EXEC(N'ALTER TABLE [DietMealItems] ADD CONSTRAINT [CK_DietMealItems_Amount] CHECK (([AmountValue] IS NULL AND [AmountUnit] IS NULL) OR ([AmountValue] IS NOT NULL AND [AmountValue] > 0 AND [AmountUnit] IS NOT NULL))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224041835_AddDietAmounts', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'DietMealItems', N'AmountValue') IS NULL OR COL_LENGTH(N'DietSubstitutions', N'AmountValue') IS NULL, 'FALTA', 'OK') AS [Colunas],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224041835_AddDietAmounts'), 'OK', 'FALTA') AS [Migration];

SELECT
    COUNT(*) AS [Quantidades],
    COUNT(q.[AmountValue]) AS [EmNumero],
    COUNT(*) - COUNT(q.[AmountValue]) AS [SoTexto]
FROM (
    SELECT [AmountValue] FROM [DietMealItems]
    UNION ALL
    SELECT [AmountValue] FROM [DietSubstitutions]) AS q;
GO
