SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    DROP INDEX [IX_WorkoutSets_WorkoutExerciseId_Position] ON [WorkoutSets];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [WorkoutSets] DROP CONSTRAINT [CK_WorkoutSets_Type];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [Users] DROP CONSTRAINT [CK_Users_Sex];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [UserHubItems] DROP CONSTRAINT [CK_UserHubItems_Item];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [RoutineSets] DROP CONSTRAINT [CK_RoutineSets_Type];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [Lists] DROP CONSTRAINT [CK_Lists_Type];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [ListItems] DROP CONSTRAINT [CK_ListItems_Done];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [DietSubstitutions] DROP CONSTRAINT [CK_DietSubstitutions_AmountUnit];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [DietNotes] DROP CONSTRAINT [CK_DietNotes_Kind];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    ALTER TABLE [DietMealItems] DROP CONSTRAINT [CK_DietMealItems_AmountUnit];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    CREATE UNIQUE INDEX [IX_WorkoutSets_WorkoutExerciseId_Position] ON [WorkoutSets] ([WorkoutExerciseId], [Position]);
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks';
END;

COMMIT;
GO

SELECT
    IIF((SELECT COUNT(*) FROM sys.index_columns AS ic
        JOIN sys.indexes AS i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
        WHERE i.name = N'IX_WorkoutSets_WorkoutExerciseId_Position' AND ic.is_included_column = 1) = 3, 'AINDA EXISTE', 'REMOVIDO') AS [Indice],
    (SELECT COUNT(*) FROM sys.check_constraints
     WHERE is_not_trusted = 0 AND name IN (
        N'CK_WorkoutSets_Type', N'CK_RoutineSets_Type', N'CK_Lists_Type', N'CK_ListItems_Done',
        N'CK_DietMealItems_AmountUnit', N'CK_DietSubstitutions_AmountUnit', N'CK_DietNotes_Kind',
        N'CK_UserHubItems_Item', N'CK_Users_Sex')) AS [Regras],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'), 'AINDA EXISTE', 'REMOVIDA') AS [Migration];
GO
