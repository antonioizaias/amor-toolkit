SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    DROP TABLE [AdminAuditLogs];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    ALTER TABLE [Users] DROP CONSTRAINT [CK_Users_ExerciseMediaAccess];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    DECLARE @var nvarchar(max);
    SELECT @var = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Users]') AND [c].[name] = N'ExerciseMediaAccess');
    IF @var IS NOT NULL EXEC(N'ALTER TABLE [Users] DROP CONSTRAINT ' + @var + ';');
    ALTER TABLE [Users] DROP COLUMN [ExerciseMediaAccess];
END;

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs';
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'Users', N'ExerciseMediaAccess') IS NULL, 'REMOVIDO', 'AINDA EXISTE') AS [Acesso],
    IIF(OBJECT_ID(N'AdminAuditLogs') IS NULL, 'REMOVIDA', 'AINDA EXISTE') AS [Auditoria],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'), 'AINDA EXISTE', 'REMOVIDA') AS [Migration];
GO
