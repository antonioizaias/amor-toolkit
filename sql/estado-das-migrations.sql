SELECT m.Ordem, m.Script,
    IIF(h.MigrationId IS NULL, 'FALTA RODAR', 'ja rodou') AS Situacao
FROM (VALUES
    (1, '20261223093306-posicao-rotinas.sql', N'20261223093306_AddRoutinePosition'),
    (2, '20261223172713-indice-e-regras.sql', N'20261223172713_AddWorkoutHistoryIndexAndChecks'),
    (3, '20261223193202-notas-exercicios.sql', N'20261223193202_AddExerciseNotes'),
    (4, '20261223233842-tipos-serie.sql', N'20261223233842_AddSetTypes'),
    (5, '20261224000448-acesso-e-auditoria.sql', N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'),
    (6, '20261224040349-pico-contracao.sql', N'20261224040349_AddPeakContraction'),
    (7, '20261224041835-dieta-quantidades.sql', N'20261224041835_AddDietAmounts')
) AS m (Ordem, Script, MigrationId)
LEFT JOIN [__EFMigrationsHistory] AS h ON h.MigrationId = m.MigrationId
ORDER BY m.Ordem;

SELECT
    (SELECT COUNT(*) FROM Exercises WHERE Code IN ('911A58D3', 'E23F1F2B')) AS SnowboardEscalada,
    (SELECT COUNT(*) FROM Workouts AS w INNER JOIN Users AS u ON u.Id = w.UserId WHERE u.IsAdmin = 1) AS MeusTreinos;
