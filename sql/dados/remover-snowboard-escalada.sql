SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;

DECLARE @Ids TABLE (Id uniqueidentifier PRIMARY KEY, Name nvarchar(100));

INSERT INTO @Ids (Id, Name)
SELECT Id, Name
FROM dbo.Exercises
WHERE Code IN ('911A58D3', 'E23F1F2B');

IF EXISTS (SELECT 1 FROM dbo.RoutineExercises WHERE ExerciseId IN (SELECT Id FROM @Ids))
    OR EXISTS (SELECT 1 FROM dbo.WorkoutExercises WHERE ExerciseId IN (SELECT Id FROM @Ids))
BEGIN
    SELECT i.Name AS Exercicio, 'Rotina' AS UsadoEm, r.Title AS Titulo, u.Name AS Usuario
    FROM @Ids AS i
    INNER JOIN dbo.RoutineExercises AS re ON re.ExerciseId = i.Id
    INNER JOIN dbo.Routines AS r ON r.Id = re.RoutineId
    INNER JOIN dbo.Users AS u ON u.Id = r.UserId
    UNION ALL
    SELECT i.Name, 'Treino feito', w.Title, u.Name
    FROM @Ids AS i
    INNER JOIN dbo.WorkoutExercises AS we ON we.ExerciseId = i.Id
    INNER JOIN dbo.Workouts AS w ON w.Id = we.WorkoutId
    INNER JOIN dbo.Users AS u ON u.Id = w.UserId;

    THROW 50001, N'Nada foi removido: o exercício está em uso nas rotinas ou treinos listados.', 1;
END;

DELETE FROM dbo.Exercises
WHERE Id IN (SELECT Id FROM @Ids);

SELECT
    (SELECT COUNT(*) FROM @Ids) AS Removidos,
    (SELECT COUNT(*) FROM dbo.Exercises WHERE Code IN ('911A58D3', 'E23F1F2B')) AS AindaNoBanco,
    (SELECT COUNT(*) FROM dbo.Exercises) AS TotalExercicios;
