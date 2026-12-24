SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

BEGIN TRY
    BEGIN TRANSACTION;

    IF (SELECT COUNT(*) FROM dbo.Users AS u
        INNER JOIN dbo.Couples AS c ON u.Id IN (c.FirstUserId, c.SecondUserId)
        WHERE u.IsAdmin = 1) <> 1
        THROW 50001, N'Deve existir exatamente um administrador, com par. Nada foi alterado.', 1;

    DECLARE @UserId uniqueidentifier = (
        SELECT IIF(c.FirstUserId = u.Id, c.SecondUserId, c.FirstUserId)
        FROM dbo.Users AS u
        INNER JOIN dbo.Couples AS c ON u.Id IN (c.FirstUserId, c.SecondUserId)
        WHERE u.IsAdmin = 1);

    DECLARE @Codigo varchar(200) = CONCAT(
        (SELECT COUNT(*) FROM dbo.RoutineFolders WHERE UserId = @UserId), '-',
        (SELECT COUNT(*) FROM dbo.Routines WHERE UserId = @UserId), '-',
        (SELECT COUNT(*) FROM dbo.Routines AS r
            INNER JOIN dbo.RoutineExercises AS e ON e.RoutineId = r.Id
            INNER JOIN dbo.RoutineSets AS s ON s.RoutineExerciseId = e.Id
            WHERE r.UserId = @UserId), '-',
        (SELECT COUNT(*) FROM dbo.Workouts WHERE UserId = @UserId), '-',
        (SELECT COUNT(*) FROM dbo.Workouts AS w
            INNER JOIN dbo.WorkoutExercises AS e ON e.WorkoutId = w.Id
            INNER JOIN dbo.WorkoutSets AS s ON s.WorkoutExerciseId = e.Id
            WHERE w.UserId = @UserId), '-',
        (SELECT COUNT(*) FROM dbo.ExerciseNotes WHERE UserId = @UserId), '-',
        (SELECT ABS(CONVERT(bigint, CHECKSUM_AGG(x.Marca))) FROM (
            SELECT BINARY_CHECKSUM(Id, UpdatedAt) AS Marca FROM dbo.RoutineFolders WHERE UserId = @UserId
            UNION ALL SELECT BINARY_CHECKSUM(Id, UpdatedAt) FROM dbo.Routines WHERE UserId = @UserId
            UNION ALL SELECT BINARY_CHECKSUM(ExerciseId, UpdatedAt) FROM dbo.ExerciseNotes WHERE UserId = @UserId
            UNION ALL SELECT BINARY_CHECKSUM(Id, FinishedAt, TotalVolumeKg) FROM dbo.Workouts WHERE UserId = @UserId) AS x));

    DECLARE @Json nvarchar(max) = (
        SELECT
            SYSDATETIMEOFFSET() AS ExportedAt,
            @Codigo AS Code,
            u.Id AS UserId,
            u.Name AS UserName,
            JSON_QUERY(ISNULL((
                SELECT f.Id, f.Name, f.CreatedAt, f.UpdatedAt
                FROM dbo.RoutineFolders AS f WHERE f.UserId = u.Id ORDER BY f.CreatedAt FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Folders,
            JSON_QUERY(ISNULL((
                SELECT r.Id, r.Title, r.FolderId, r.Position, r.CreatedAt, r.UpdatedAt,
                    JSON_QUERY(ISNULL((
                        SELECT e.Position, e.RestSeconds, e.PeakContraction, JSON_QUERY((
                SELECT x.Id, x.Code, x.Name, x.Type, x.MuscleGroup, x.Equipment,
                    JSON_QUERY(ISNULL((
                        SELECT '[' + STRING_AGG('"' + m.MuscleGroup + '"', ',') + ']'
                        FROM dbo.ExerciseSecondaryMuscles AS m WHERE m.ExerciseId = x.Id), '[]')) AS SecondaryMuscleGroups
                FROM dbo.Exercises AS x WHERE x.Id = e.ExerciseId
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS Exercise,
                            JSON_QUERY(ISNULL((
                                SELECT s.Position, s.Type, s.WeightKg, s.RepsMin, s.RepsMax, s.DurationMinSeconds, s.DurationMaxSeconds
                                FROM dbo.RoutineSets AS s WHERE s.RoutineExerciseId = e.Id ORDER BY s.Position FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Sets
                        FROM dbo.RoutineExercises AS e WHERE e.RoutineId = r.Id ORDER BY e.Position FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Exercises
                FROM dbo.Routines AS r WHERE r.UserId = u.Id ORDER BY r.CreatedAt FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Routines,
            JSON_QUERY(ISNULL((
                SELECT w.Id, w.RoutineId, w.Title, w.StartedAt, w.FinishedAt, w.DurationSeconds, w.TotalVolumeKg, w.TotalSets, w.CreatedAt,
                    JSON_QUERY(ISNULL((
                        SELECT e.Position, e.ExerciseName, e.RestSeconds, e.PeakContraction, JSON_QUERY((
                SELECT x.Id, x.Code, x.Name, x.Type, x.MuscleGroup, x.Equipment,
                    JSON_QUERY(ISNULL((
                        SELECT '[' + STRING_AGG('"' + m.MuscleGroup + '"', ',') + ']'
                        FROM dbo.ExerciseSecondaryMuscles AS m WHERE m.ExerciseId = x.Id), '[]')) AS SecondaryMuscleGroups
                FROM dbo.Exercises AS x WHERE x.Id = e.ExerciseId
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS Exercise,
                            JSON_QUERY(ISNULL((
                                SELECT s.Position, s.Type, s.WeightKg, s.Reps, s.DurationSeconds
                                FROM dbo.WorkoutSets AS s WHERE s.WorkoutExerciseId = e.Id ORDER BY s.Position FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Sets
                        FROM dbo.WorkoutExercises AS e WHERE e.WorkoutId = w.Id ORDER BY e.Position FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Exercises
                FROM dbo.Workouts AS w WHERE w.UserId = u.Id ORDER BY w.FinishedAt FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Workouts,
            JSON_QUERY(ISNULL((
                SELECT n.Text, n.UpdatedAt, JSON_QUERY((
                SELECT x.Id, x.Code, x.Name, x.Type, x.MuscleGroup, x.Equipment,
                    JSON_QUERY(ISNULL((
                        SELECT '[' + STRING_AGG('"' + m.MuscleGroup + '"', ',') + ']'
                        FROM dbo.ExerciseSecondaryMuscles AS m WHERE m.ExerciseId = x.Id), '[]')) AS SecondaryMuscleGroups
                FROM dbo.Exercises AS x WHERE x.Id = n.ExerciseId
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS Exercise
                FROM dbo.ExerciseNotes AS n WHERE n.UserId = u.Id ORDER BY n.UpdatedAt FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Notes
        FROM dbo.Users AS u WHERE u.Id = @UserId
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    COMMIT TRANSACTION;
    SELECT @Json;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
