SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224151056_RemoveListOwner'
)
BEGIN
    DROP INDEX [IX_Lists_CoupleId_Type] ON [Lists];
    ALTER TABLE [Lists] ADD [OwnerUserId] uniqueidentifier NULL;

    EXEC(N'CREATE UNIQUE INDEX [IX_Lists_CoupleId_Type_OwnerUserId] ON [Lists] ([CoupleId], [Type], [OwnerUserId])');
    EXEC(N'CREATE INDEX [IX_Lists_OwnerUserId] ON [Lists] ([OwnerUserId])');
    EXEC(N'ALTER TABLE [Lists] ADD CONSTRAINT [FK_Lists_Users_OwnerUserId]
        FOREIGN KEY ([OwnerUserId]) REFERENCES [Users] ([Id])');

    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] IN (N'20261224151056_RemoveListOwner', N'20261224151036_RemoveReminders');
END;

COMMIT;
GO

SELECT IIF(COL_LENGTH(N'Lists', N'OwnerUserId') IS NULL, 'FALTA', 'OK') AS [Coluna];
GO
