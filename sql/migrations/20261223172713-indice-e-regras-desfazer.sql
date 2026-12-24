SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    ALTER TABLE [WorkoutSets] DROP CONSTRAINT [CK_WorkoutSets_Values];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    ALTER TABLE [Workouts] DROP CONSTRAINT [CK_Workouts_Period];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    DROP INDEX [IX_WorkoutExercises_WorkoutId_Position] ON [WorkoutExercises];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    ALTER TABLE [WeightEntries] DROP CONSTRAINT [CK_WeightEntries_WeightKg];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    ALTER TABLE [Users] DROP CONSTRAINT [CK_Users_BirthDate];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    ALTER TABLE [Users] DROP CONSTRAINT [CK_Users_Cpf];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    ALTER TABLE [RoutineSets] DROP CONSTRAINT [CK_RoutineSets_Ranges];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    CREATE UNIQUE INDEX [IX_WorkoutExercises_WorkoutId_Position] ON [WorkoutExercises] ([WorkoutId], [Position]);
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks';
END;

COMMIT;
GO

SELECT
    IIF(EXISTS (
        SELECT * FROM sys.index_columns AS ic
        JOIN sys.indexes AS i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
        WHERE i.name = N'IX_WorkoutExercises_WorkoutId_Position' AND ic.is_included_column = 1), 'AINDA EXISTE', 'REMOVIDA') AS [Indice],
    (SELECT COUNT(*) FROM sys.check_constraints
     WHERE is_not_trusted = 0 AND name IN (
        N'CK_Workouts_Period', N'CK_WorkoutSets_Values', N'CK_RoutineSets_Ranges',
        N'CK_WeightEntries_WeightKg', N'CK_Users_BirthDate', N'CK_Users_Cpf')) AS [Regras],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'), 'AINDA EXISTE', 'REMOVIDA') AS [Migration];
GO
