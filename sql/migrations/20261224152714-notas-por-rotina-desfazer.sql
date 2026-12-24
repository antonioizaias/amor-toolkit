-- Apaga as notas gravadas nas rotinas. As notas antigas, de ExerciseNotes, continuam no banco.
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224152714_AddRoutineExerciseNotes'
)
BEGIN
    ALTER TABLE [RoutineExercises] DROP COLUMN [Note];

    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224152714_AddRoutineExerciseNotes';
END;

COMMIT;
GO

SELECT IIF(COL_LENGTH(N'RoutineExercises', N'Note') IS NULL, 'OK', 'AINDA EXISTE') AS [Notas];
GO
