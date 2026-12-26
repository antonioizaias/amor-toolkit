SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226040836_AddRelationshipHubItem'
)
BEGIN
    ALTER TABLE [UserHubItems] DROP CONSTRAINT [CK_UserHubItems_Item];

    EXEC(N'ALTER TABLE [UserHubItems] ADD CONSTRAINT [CK_UserHubItems_Item] CHECK ([Item] IN (''ShoppingList'', ''Diet'', ''Movies'', ''Series'', ''Progress'', ''Workout'', ''Bmi'', ''Profile'', ''Relationship''))');

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261226040836_AddRelationshipHubItem', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(EXISTS (
        SELECT * FROM sys.check_constraints
        WHERE [name] = N'CK_UserHubItems_Item' AND [definition] LIKE N'%Relationship%'), 'OK', 'FALTA') AS [Item],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261226040836_AddRelationshipHubItem'), 'OK', 'FALTA') AS [Migration];
GO
