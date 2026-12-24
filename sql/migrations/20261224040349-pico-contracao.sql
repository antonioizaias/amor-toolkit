SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224040349_AddPeakContraction'
)
BEGIN
    IF COL_LENGTH(N'WorkoutSets', N'Type') IS NULL
        THROW 50000, N'Rode antes 20261223233842-tipos-serie.sql.', 1;

    ALTER TABLE [WorkoutExercises] ADD [PeakContraction] bit NOT NULL DEFAULT CAST(0 AS bit);
    ALTER TABLE [RoutineExercises] ADD [PeakContraction] bit NOT NULL DEFAULT CAST(0 AS bit);

    EXEC(N'UPDATE [WorkoutSets] SET [Type] = ''Strength'' WHERE [Type] = ''Failure'';
    UPDATE [RoutineSets] SET [Type] = ''Strength'' WHERE [Type] = ''Failure'';');

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224040349_AddPeakContraction', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'WorkoutExercises', N'PeakContraction') IS NULL, 'FALTA', 'OK') AS [Treinos],
    IIF(COL_LENGTH(N'RoutineExercises', N'PeakContraction') IS NULL, 'FALTA', 'OK') AS [Rotinas],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224040349_AddPeakContraction'), 'OK', 'FALTA') AS [Migration];
GO
