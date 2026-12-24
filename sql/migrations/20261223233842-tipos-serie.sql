SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223233842_AddSetTypes'
)
BEGIN
    ALTER TABLE [WorkoutSets] ADD [Type] varchar(20) NOT NULL DEFAULT 'Normal';
    ALTER TABLE [RoutineSets] ADD [Type] varchar(20) NOT NULL DEFAULT 'Normal';

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223233842_AddSetTypes', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'WorkoutSets', N'Type') IS NULL, 'FALTA', 'OK') AS [Treinos],
    IIF(COL_LENGTH(N'RoutineSets', N'Type') IS NULL, 'FALTA', 'OK') AS [Rotinas],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261223233842_AddSetTypes'), 'OK', 'FALTA') AS [Migration];
GO
