SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224151056_RemoveListOwner'
)
BEGIN
    IF NOT EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224151036_RemoveReminders')
        THROW 50000, N'Rode antes 20261224151036-remover-lembretes.sql.', 1;

    DELETE FROM [Lists] WHERE [Type] = 'Reminder';
    DELETE FROM [UserHubItems] WHERE [Item] = 'Reminders';

    ALTER TABLE [Lists] DROP CONSTRAINT [FK_Lists_Users_OwnerUserId];
    DROP INDEX [IX_Lists_CoupleId_Type_OwnerUserId] ON [Lists];
    DROP INDEX [IX_Lists_OwnerUserId] ON [Lists];
    ALTER TABLE [Lists] DROP COLUMN [OwnerUserId];
    CREATE UNIQUE INDEX [IX_Lists_CoupleId_Type] ON [Lists] ([CoupleId], [Type]);

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224151056_RemoveListOwner', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'Lists', N'OwnerUserId') IS NULL, 'OK', 'AINDA EXISTE') AS [Coluna],
    IIF(EXISTS (
        SELECT * FROM sys.indexes
        WHERE [name] = N'IX_Lists_CoupleId_Type' AND [is_unique] = 1), 'OK', 'FALTA') AS [Indice],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224151056_RemoveListOwner'), 'OK', 'FALTA') AS [Migration];
GO
