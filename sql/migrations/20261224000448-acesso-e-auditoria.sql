SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    ALTER TABLE [Users] ADD [ExerciseMediaAccess] varchar(20) NOT NULL DEFAULT 'Images';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    EXEC(N'UPDATE [Users] SET [ExerciseMediaAccess] = ''ImagesAndVideos'';');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    CREATE TABLE [AdminAuditLogs] (
        [Id] uniqueidentifier NOT NULL,
        [OccurredAt] datetimeoffset NOT NULL,
        [AdminId] uniqueidentifier NOT NULL,
        [AdminName] nvarchar(100) NOT NULL,
        [Action] nvarchar(100) NOT NULL,
        [TargetUserId] uniqueidentifier NULL,
        [TargetName] nvarchar(203) NULL,
        [Method] varchar(10) NOT NULL,
        [Path] nvarchar(300) NOT NULL,
        [IpAddress] varchar(45) NULL,
        [UserAgent] nvarchar(256) NULL,
        [StatusCode] int NULL,
        [Changes] nvarchar(max) NULL,
        CONSTRAINT [PK_AdminAuditLogs] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    EXEC(N'ALTER TABLE [Users] ADD CONSTRAINT [CK_Users_ExerciseMediaAccess] CHECK ([ExerciseMediaAccess] IN (''None'', ''Images'', ''ImagesAndVideos''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    CREATE INDEX [IX_AdminAuditLogs_OccurredAt] ON [AdminAuditLogs] ([OccurredAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(COL_LENGTH(N'Users', N'ExerciseMediaAccess') IS NULL, 'FALTA', 'OK') AS [Acesso],
    IIF(OBJECT_ID(N'AdminAuditLogs') IS NULL, 'FALTA', 'OK') AS [Auditoria],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'), 'OK', 'FALTA') AS [Migration];
GO
