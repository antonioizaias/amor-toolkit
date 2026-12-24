SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224140444_AddSupersets'
)
BEGIN
    ALTER TABLE [WorkoutExercises] DROP COLUMN [SupersetGroup];
    ALTER TABLE [RoutineExercises] DROP COLUMN [SupersetGroup];

    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224140444_AddSupersets';
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'WorkoutExercises', N'SupersetGroup') IS NULL, 'OK', 'AINDA EXISTE') AS [Treinos],
    IIF(COL_LENGTH(N'RoutineExercises', N'SupersetGroup') IS NULL, 'OK', 'AINDA EXISTE') AS [Rotinas];
GO
