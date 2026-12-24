SELECT m.Recurso,
    IIF(h.MigrationId IS NULL, 'FALTA RODAR A MIGRATION', 'OK') AS Situacao
FROM (VALUES
    (1, 'Notas dos exercicios', N'20261223193202_AddExerciseNotes'),
    (2, 'Tipos de serie', N'20261223233842_AddSetTypes'),
    (3, 'Pico de contracao', N'20261224040349_AddPeakContraction')
) AS m (Ordem, Recurso, MigrationId)
LEFT JOIN [__EFMigrationsHistory] AS h ON h.MigrationId = m.MigrationId
ORDER BY m.Ordem;
GO

SELECT u.Name AS Pessoa, e.Name AS Exercicio, n.Text AS Nota,
    IIF(n.Text COLLATE Latin1_General_BIN2 LIKE N'%[À-ÿ]%', 'sim', 'nao') AS TemAcento,
    n.UpdatedAt AT TIME ZONE 'SA Eastern Standard Time' AS SalvaEm
FROM ExerciseNotes AS n
JOIN Users AS u ON u.Id = n.UserId
JOIN Exercises AS e ON e.Id = n.ExerciseId
ORDER BY n.UpdatedAt DESC;
GO

SELECT x.Origem, x.Tipo, COUNT(*) AS Series
FROM (
    SELECT 'Rotinas' AS Origem, s.Type AS Tipo FROM RoutineSets AS s
    UNION ALL
    SELECT 'Treinos', s.Type FROM WorkoutSets AS s
) AS x
GROUP BY x.Origem, x.Tipo
ORDER BY x.Origem, x.Tipo;
GO

SELECT u.Name AS Pessoa, f.Name AS Pasta, r.Title AS Rotina,
    re.Position AS Ordem, e.Name AS Exercicio, re.RestSeconds AS DescansoSegundos,
    IIF(re.PeakContraction = 1, 'sim', 'nao') AS PicoDeContracao,
    s.Series,
    r.UpdatedAt AT TIME ZONE 'SA Eastern Standard Time' AS RotinaSalvaEm
FROM Routines AS r
JOIN Users AS u ON u.Id = r.UserId
LEFT JOIN RoutineFolders AS f ON f.Id = r.FolderId
LEFT JOIN RoutineExercises AS re ON re.RoutineId = r.Id
LEFT JOIN Exercises AS e ON e.Id = re.ExerciseId
OUTER APPLY (
    SELECT STRING_AGG(CAST(CONCAT(
        CASE rs.Type WHEN 'Warmup' THEN 'A' WHEN 'Feeder' THEN 'R' WHEN 'Strength' THEN 'F' WHEN 'Normal' THEN 'N' ELSE rs.Type END,
        ': ' + CONVERT(varchar(20), rs.WeightKg) + ' kg',
        IIF(rs.RepsMin IS NULL, NULL, CONCAT(' x ', rs.RepsMin, IIF(rs.RepsMax > rs.RepsMin, CONCAT('-', rs.RepsMax), NULL))),
        IIF(rs.DurationMinSeconds IS NULL, NULL, CONCAT(' ', rs.DurationMinSeconds, IIF(rs.DurationMaxSeconds > rs.DurationMinSeconds, CONCAT('-', rs.DurationMaxSeconds), NULL), ' s'))
    ) AS nvarchar(max)), ' | ') WITHIN GROUP (ORDER BY rs.Position) AS Series
    FROM RoutineSets AS rs
    WHERE rs.RoutineExerciseId = re.Id
) AS s
ORDER BY r.UpdatedAt DESC, r.Id, re.Position;
GO

SELECT u.Name AS Pessoa, w.Title AS Treino,
    IIF(w.RoutineId IS NULL, 'sem rotina', 'rotina') AS Origem,
    w.StartedAt AT TIME ZONE 'SA Eastern Standard Time' AS Inicio,
    we.Position AS Ordem, we.ExerciseName AS Exercicio, we.RestSeconds AS DescansoSegundos,
    IIF(we.PeakContraction = 1, 'sim', 'nao') AS PicoDeContracao,
    s.Series,
    w.TotalSets AS SeriesDoTreino, w.TotalVolumeKg AS VolumeDoTreinoKg,
    w.CreatedAt AT TIME ZONE 'SA Eastern Standard Time' AS SalvoEm
FROM (SELECT TOP (10) * FROM Workouts ORDER BY StartedAt DESC, Id) AS w
JOIN Users AS u ON u.Id = w.UserId
LEFT JOIN WorkoutExercises AS we ON we.WorkoutId = w.Id
OUTER APPLY (
    SELECT STRING_AGG(CAST(CONCAT(
        CASE ws.Type WHEN 'Warmup' THEN 'A' WHEN 'Feeder' THEN 'R' WHEN 'Strength' THEN 'F' WHEN 'Normal' THEN 'N' ELSE ws.Type END,
        ': ', ws.WeightKg, ' kg',
        IIF(ws.DurationSeconds IS NULL, CONCAT(' x ', ws.Reps), CONCAT(' ', ws.DurationSeconds, ' s'))
    ) AS nvarchar(max)), ' | ') WITHIN GROUP (ORDER BY ws.Position) AS Series
    FROM WorkoutSets AS ws
    WHERE ws.WorkoutExerciseId = we.Id
) AS s
ORDER BY w.StartedAt DESC, w.Id, we.Position;
GO
