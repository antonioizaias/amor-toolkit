SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223193202_AddExerciseNotes'
)
BEGIN
    CREATE TABLE [ExerciseNotes] (
        [UserId] uniqueidentifier NOT NULL,
        [ExerciseId] uniqueidentifier NOT NULL,
        [Text] nvarchar(2000) NOT NULL,
        [UpdatedAt] datetimeoffset NOT NULL,
        CONSTRAINT [PK_ExerciseNotes] PRIMARY KEY ([UserId], [ExerciseId]),
        CONSTRAINT [FK_ExerciseNotes_Exercises_ExerciseId] FOREIGN KEY ([ExerciseId]) REFERENCES [Exercises] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_ExerciseNotes_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );

    CREATE INDEX [IX_ExerciseNotes_ExerciseId] ON [ExerciseNotes] ([ExerciseId]);

    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223193202_AddExerciseNotes', N'10.0.16');
END;

COMMIT;
GO

SELECT
    IIF(OBJECT_ID(N'ExerciseNotes') IS NULL, 'FALTA', 'OK') AS [Tabela],
    IIF(EXISTS (
        SELECT * FROM [__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261223193202_AddExerciseNotes'), 'OK', 'FALTA') AS [Migration],
    (SELECT COUNT(*) FROM sys.foreign_keys WHERE [parent_object_id] = OBJECT_ID(N'ExerciseNotes')) AS [Chaves];
GO
