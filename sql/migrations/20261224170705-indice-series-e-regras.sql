SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    DROP INDEX [IX_WorkoutSets_WorkoutExerciseId_Position] ON [WorkoutSets];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    CREATE UNIQUE INDEX [IX_WorkoutSets_WorkoutExerciseId_Position] ON [WorkoutSets] ([WorkoutExerciseId], [Position]) INCLUDE ([WeightKg], [Reps], [DurationSeconds]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [WorkoutSets] ADD CONSTRAINT [CK_WorkoutSets_Type] CHECK ([Type] IN (''Normal'', ''Warmup'', ''Feeder'', ''Strength'', ''BackOff'', ''Pump'', ''MuscleRound'', ''Drop'', ''Strip'', ''Cluster'', ''RestPause''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [Users] ADD CONSTRAINT [CK_Users_Sex] CHECK ([Sex] IN (''Male'', ''Female''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [UserHubItems] ADD CONSTRAINT [CK_UserHubItems_Item] CHECK ([Item] IN (''ShoppingList'', ''Diet'', ''Movies'', ''Series'', ''Progress'', ''Workout'', ''Bmi'', ''Profile''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [RoutineSets] ADD CONSTRAINT [CK_RoutineSets_Type] CHECK ([Type] IN (''Normal'', ''Warmup'', ''Feeder'', ''Strength'', ''BackOff'', ''Pump'', ''MuscleRound'', ''Drop'', ''Strip'', ''Cluster'', ''RestPause''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [Lists] ADD CONSTRAINT [CK_Lists_Type] CHECK ([Type] IN (''Shopping'', ''Todo'', ''Movie'', ''Series''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [ListItems] ADD CONSTRAINT [CK_ListItems_Done] CHECK (([IsDone] = 0 AND [DoneAt] IS NULL AND [DoneByUserId] IS NULL) OR ([IsDone] = 1 AND [DoneAt] IS NOT NULL AND [DoneByUserId] IS NOT NULL))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [DietSubstitutions] ADD CONSTRAINT [CK_DietSubstitutions_AmountUnit] CHECK ([AmountUnit] IN (''Gram'', ''Milliliter'', ''Unit''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [DietNotes] ADD CONSTRAINT [CK_DietNotes_Kind] CHECK ([Kind] IN (''Highlight'', ''Note''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [DietMealItems] ADD CONSTRAINT [CK_DietMealItems_AmountUnit] CHECK ([AmountUnit] IN (''Gram'', ''Milliliter'', ''Unit''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224170705_AddSetIndexColumnsAndEnumChecks', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF((SELECT COUNT(*) FROM sys.index_columns AS ic
        JOIN sys.indexes AS i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
        WHERE i.name = N'IX_WorkoutSets_WorkoutExerciseId_Position' AND ic.is_included_column = 1) = 3, 'OK', 'FALTA') AS [Indice],
    (SELECT COUNT(*) FROM sys.check_constraints
     WHERE is_not_trusted = 0 AND name IN (
        N'CK_WorkoutSets_Type', N'CK_RoutineSets_Type', N'CK_Lists_Type', N'CK_ListItems_Done',
        N'CK_DietMealItems_AmountUnit', N'CK_DietSubstitutions_AmountUnit', N'CK_DietNotes_Kind',
        N'CK_UserHubItems_Item', N'CK_Users_Sex')) AS [Regras],
    IIF((SELECT COUNT(*) FROM sys.check_constraints
        WHERE name IN (N'CK_WorkoutSets_Type', N'CK_RoutineSets_Type')
            AND definition LIKE N'%RestPause%') = 2, 'OK', 'FALTA') AS [Tipos],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks'), 'OK', 'FALTA') AS [Migration];
GO
