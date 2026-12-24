SET NOCOUNT ON;
SET XACT_ABORT ON;

IF COL_LENGTH(N'dbo.RoutineExercises', N'Note') IS NULL
    THROW 50001, N'Rode antes 20261224152714-notas-por-rotina.sql. Nada foi gravado.', 1;
GO

-- Copia a nota antiga, que era uma por exercício, para cada rotina que tem o exercício.
-- Rotina que já tem alguma nota não é alterada. As notas antigas continuam em ExerciseNotes.
BEGIN TRANSACTION;

DECLARE @Changed TABLE (RoutineId uniqueidentifier NOT NULL);

UPDATE re
SET Note = n.Text
OUTPUT inserted.RoutineId INTO @Changed
FROM dbo.RoutineExercises AS re
INNER JOIN dbo.Routines AS r ON r.Id = re.RoutineId
INNER JOIN dbo.ExerciseNotes AS n ON n.UserId = r.UserId AND n.ExerciseId = re.ExerciseId
WHERE DATALENGTH(n.Text) > 0
    AND NOT EXISTS (
        SELECT 1 FROM dbo.RoutineExercises AS other WHERE other.RoutineId = r.Id AND other.Note IS NOT NULL);

UPDATE dbo.Routines
SET UpdatedAt = SYSUTCDATETIME()
WHERE Id IN (SELECT RoutineId FROM @Changed);

COMMIT;

SELECT COUNT(DISTINCT RoutineId) AS RotinasAlteradasAgora, COUNT(*) AS NotasCopiadasAgora,
    (SELECT COUNT(*) FROM dbo.RoutineExercises WHERE Note IS NOT NULL) AS NotasNasRotinas,
    (SELECT COUNT(*) FROM dbo.ExerciseNotes WHERE DATALENGTH(Text) > 0) AS NotasAntigas
FROM @Changed;
