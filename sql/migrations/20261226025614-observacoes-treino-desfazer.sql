SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226025614_AddWorkoutExerciseObservations'
)
BEGIN
    ALTER TABLE [WorkoutExercises] DROP COLUMN [Observation];

    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226025614_AddWorkoutExerciseObservations';
END;

COMMIT;
GO

SELECT IIF(COL_LENGTH(N'WorkoutExercises', N'Observation') IS NULL, 'OK', 'AINDA EXISTE') AS [Observacoes];
GO
