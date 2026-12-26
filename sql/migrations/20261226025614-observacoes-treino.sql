SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226025614_AddWorkoutExerciseObservations'
)
BEGIN
    IF NOT EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224170705_AddSetIndexColumnsAndEnumChecks')
        THROW 50000, N'Rode antes 20261224170705-indice-series-e-regras.sql.', 1;

    ALTER TABLE [WorkoutExercises] ADD [Observation] nvarchar(2000) NULL;

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261226025614_AddWorkoutExerciseObservations', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'WorkoutExercises', N'Observation') = 4000, 'OK', 'FALTA') AS [Observacoes],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261226025614_AddWorkoutExerciseObservations'), 'OK', 'FALTA') AS [Migration];
GO
