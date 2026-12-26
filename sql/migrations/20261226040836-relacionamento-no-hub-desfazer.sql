SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226040836_AddRelationshipHubItem'
)
BEGIN
    DELETE FROM [UserHubItems] WHERE [Item] = 'Relationship';

    ALTER TABLE [UserHubItems] DROP CONSTRAINT [CK_UserHubItems_Item];

    EXEC(N'ALTER TABLE [UserHubItems] ADD CONSTRAINT [CK_UserHubItems_Item] CHECK ([Item] IN (''ShoppingList'', ''Diet'', ''Movies'', ''Series'', ''Progress'', ''Workout'', ''Bmi'', ''Profile''))');

    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226040836_AddRelationshipHubItem';
END;

COMMIT;
GO

SELECT IIF(EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226040836_AddRelationshipHubItem'), 'AINDA EXISTE', 'OK') AS [Migration];
GO
