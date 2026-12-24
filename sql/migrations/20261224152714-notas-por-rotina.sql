SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224152714_AddRoutineExerciseNotes'
)
BEGIN
    IF NOT EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224140444_AddSupersets')
        THROW 50000, N'Rode antes 20261224140444-superseries.sql.', 1;

    ALTER TABLE [RoutineExercises] ADD [Note] nvarchar(2000) NULL;

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224152714_AddRoutineExerciseNotes', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'RoutineExercises', N'Note') = 4000, 'OK', 'FALTA') AS [Notas],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224152714_AddRoutineExerciseNotes'), 'OK', 'FALTA') AS [Migration];
GO
