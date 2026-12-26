SELECT m.Ordem, m.Script,
    IIF(h.MigrationId IS NULL, 'FALTA RODAR', 'ja rodou') AS Situacao
FROM (VALUES
    (1, '20261223093306-posicao-rotinas.sql', N'20261223093306_AddRoutinePosition'),
    (2, '20261223172713-indice-e-regras.sql', N'20261223172713_AddWorkoutHistoryIndexAndChecks'),
    (3, '20261223193202-notas-exercicios.sql', N'20261223193202_AddExerciseNotes'),
    (4, '20261223233842-tipos-serie.sql', N'20261223233842_AddSetTypes'),
    (5, '20261224000448-acesso-e-auditoria.sql', N'20261224000448_AddExerciseMediaAccessAndAdminAuditLogs'),
    (6, '20261224040349-pico-contracao.sql', N'20261224040349_AddPeakContraction'),
    (7, '20261224041835-dieta-quantidades.sql', N'20261224041835_AddDietAmounts'),
    (8, '20261224045317-catalogo-exercicios.sql', N'20261224045317_ReplaceExerciseCatalog'),
    (9, '20261224140444-superseries.sql', N'20261224140444_AddSupersets'),
    (10, '20261224151036-remover-lembretes.sql', N'20261224151036_RemoveReminders'),
    (11, '20261224151056-remover-dono-das-listas.sql', N'20261224151056_RemoveListOwner'),
    (12, '20261224152714-notas-por-rotina.sql', N'20261224152714_AddRoutineExerciseNotes'),
    (13, '20261224170705-indice-series-e-regras.sql', N'20261224170705_AddSetIndexColumnsAndEnumChecks'),
    (14, '20261226025614-observacoes-treino.sql', N'20261226025614_AddWorkoutExerciseObservations'),
    (15, '20261226040836-relacionamento-no-hub.sql', N'20261226040836_AddRelationshipHubItem')
) AS m (Ordem, Script, MigrationId)
LEFT JOIN [__EFMigrationsHistory] AS h ON h.MigrationId = m.MigrationId
ORDER BY m.Ordem;
