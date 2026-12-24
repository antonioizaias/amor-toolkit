SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224140444_AddSupersets'
)
BEGIN
    IF NOT EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224045317_ReplaceExerciseCatalog')
        THROW 50000, N'Rode antes 20261224045317-catalogo-exercicios.sql.', 1;

    ALTER TABLE [WorkoutExercises] ADD [SupersetGroup] int NULL;
    ALTER TABLE [RoutineExercises] ADD [SupersetGroup] int NULL;

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224140444_AddSupersets', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'WorkoutExercises', N'SupersetGroup') IS NULL, 'FALTA', 'OK') AS [Treinos],
    IIF(COL_LENGTH(N'RoutineExercises', N'SupersetGroup') IS NULL, 'FALTA', 'OK') AS [Rotinas],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224140444_AddSupersets'), 'OK', 'FALTA') AS [Migration];
GO
