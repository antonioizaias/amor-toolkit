SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    DROP INDEX [IX_WorkoutExercises_WorkoutId_Position] ON [WorkoutExercises];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [WorkoutSets] ADD CONSTRAINT [CK_WorkoutSets_Values] CHECK ([WeightKg] >= 0 AND [Reps] >= 0 AND [DurationSeconds] > 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [Workouts] ADD CONSTRAINT [CK_Workouts_Period] CHECK ([FinishedAt] > [StartedAt] AND [DurationSeconds] >= 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    CREATE UNIQUE INDEX [IX_WorkoutExercises_WorkoutId_Position] ON [WorkoutExercises] ([WorkoutId], [Position]) INCLUDE ([ExerciseId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [WeightEntries] ADD CONSTRAINT [CK_WeightEntries_WeightKg] CHECK ([WeightKg] > 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [Users] ADD CONSTRAINT [CK_Users_BirthDate] CHECK ([BirthDate] >= ''1900-01-01'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [Users] ADD CONSTRAINT [CK_Users_Cpf] CHECK ([Cpf] NOT LIKE ''%[^0-9]%'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    EXEC(N'ALTER TABLE [RoutineSets] ADD CONSTRAINT [CK_RoutineSets_Ranges] CHECK ([WeightKg] >= 0 AND [RepsMin] >= 0 AND [RepsMin] <= [RepsMax] AND [DurationMinSeconds] > 0 AND [DurationMinSeconds] <= [DurationMaxSeconds])');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223172713_AddWorkoutHistoryIndexAndChecks', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(EXISTS (
        SELECT * FROM sys.index_columns AS ic
        JOIN sys.indexes AS i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
        WHERE i.name = N'IX_WorkoutExercises_WorkoutId_Position' AND ic.is_included_column = 1), 'OK', 'FALTA') AS [Indice],
    (SELECT COUNT(*) FROM sys.check_constraints
     WHERE is_not_trusted = 0 AND name IN (
        N'CK_Workouts_Period', N'CK_WorkoutSets_Values', N'CK_RoutineSets_Ranges',
        N'CK_WeightEntries_WeightKg', N'CK_Users_BirthDate', N'CK_Users_Cpf')) AS [Regras],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261223172713_AddWorkoutHistoryIndexAndChecks'), 'OK', 'FALTA') AS [Migration];
GO
