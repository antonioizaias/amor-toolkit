SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    ALTER TABLE [DietSubstitutions] DROP CONSTRAINT [CK_DietSubstitutions_Amount];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    ALTER TABLE [DietMealItems] DROP CONSTRAINT [CK_DietMealItems_Amount];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    DECLARE @var nvarchar(max);
    SELECT @var = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[DietSubstitutions]') AND [c].[name] = N'AmountUnit');
    IF @var IS NOT NULL EXEC(N'ALTER TABLE [DietSubstitutions] DROP CONSTRAINT ' + @var + ';');
    ALTER TABLE [DietSubstitutions] DROP COLUMN [AmountUnit];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    DECLARE @var1 nvarchar(max);
    SELECT @var1 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[DietSubstitutions]') AND [c].[name] = N'AmountValue');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [DietSubstitutions] DROP CONSTRAINT ' + @var1 + ';');
    ALTER TABLE [DietSubstitutions] DROP COLUMN [AmountValue];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    DECLARE @var2 nvarchar(max);
    SELECT @var2 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[DietMealItems]') AND [c].[name] = N'AmountUnit');
    IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [DietMealItems] DROP CONSTRAINT ' + @var2 + ';');
    ALTER TABLE [DietMealItems] DROP COLUMN [AmountUnit];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    DECLARE @var3 nvarchar(max);
    SELECT @var3 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[DietMealItems]') AND [c].[name] = N'AmountValue');
    IF @var3 IS NOT NULL EXEC(N'ALTER TABLE [DietMealItems] DROP CONSTRAINT ' + @var3 + ';');
    ALTER TABLE [DietMealItems] DROP COLUMN [AmountValue];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts'
)
BEGIN
    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224041835_AddDietAmounts';
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'DietMealItems', N'AmountValue') IS NULL AND COL_LENGTH(N'DietSubstitutions', N'AmountValue') IS NULL, 'REMOVIDAS', 'AINDA EXISTEM') AS [Colunas],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224041835_AddDietAmounts'), 'AINDA EXISTE', 'REMOVIDA') AS [Migration];
GO
