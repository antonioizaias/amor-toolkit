SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224140444_AddSupersets')
    THROW 50000, N'Rode antes 20261224140444-superseries.sql.', 1;

DELETE FROM [Lists] WHERE [Type] = 'Reminder';
DELETE FROM [UserHubItems] WHERE [Item] = 'Reminders';

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224151036_RemoveReminders'
)
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224151036_RemoveReminders', N'10.0.16');

COMMIT;
GO

SELECT
    IIF(EXISTS (SELECT * FROM [Lists] WHERE [Type] = 'Reminder'), 'AINDA EXISTE', 'OK') AS [Listas],
    IIF(EXISTS (SELECT * FROM [UserHubItems] WHERE [Item] = 'Reminders'), 'AINDA EXISTE', 'OK') AS [Hub],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224151036_RemoveReminders'), 'OK', 'FALTA') AS [Migration];
GO
