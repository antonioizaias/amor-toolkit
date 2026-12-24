SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223093306_AddRoutinePosition'
)
BEGIN
    ALTER TABLE [Routines] ADD [Position] float NULL;

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223093306_AddRoutinePosition', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'Routines', N'Position') IS NULL, 'FALTA', 'OK') AS [Coluna],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261223093306_AddRoutinePosition'), 'OK', 'FALTA') AS [Migration],
    (SELECT COUNT(*) FROM [Routines]) AS [Rotinas],
    (SELECT COUNT(*) FROM [Routines] WHERE [Position] IS NOT NULL) AS [ComPosicao];
GO
