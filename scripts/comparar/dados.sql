-- Dados para comparar dois bancos com diff (só leitura).
-- Linhas por tabela, e a dieta de cada pessoa item a item, no mesmo formato venha ela das tabelas novas
-- (depois da NormalizeDietPlans) ou do JSON antigo (DietPlans.Content). Assim um banco já migrado pode ser
-- comparado com um que ainda não foi.
SET NOCOUNT ON;

SELECT CONCAT_WS('|', 'linhas', t.[name] COLLATE DATABASE_DEFAULT, CAST(SUM(p.[rows]) AS varchar(20)))
FROM sys.tables AS t
INNER JOIN sys.partitions AS p ON p.[object_id] = t.[object_id] AND p.[index_id] IN (0, 1)
WHERE t.[is_ms_shipped] = 0
GROUP BY t.[name]
ORDER BY t.[name];

-- As consultas vão em EXEC porque cada banco pode não ter as tabelas novas ou não ter mais a coluna Content.
IF OBJECT_ID(N'[DietMealItems]', N'U') IS NOT NULL
    EXEC(N'SELECT CONCAT_WS(''|'', ''refeicao'', u.[Email], m.[Position], m.[Name],
        CONVERT(char(5), m.[Time], 108), ISNULL(m.[Note], ''-''))
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    INNER JOIN [DietMeals] AS m ON m.[DietPlanId] = p.[Id]
    ORDER BY u.[Email], m.[Position];

    SELECT CONCAT_WS(''|'', ''opcao'', u.[Email], m.[Position], o.[Position],
        ISNULL(NULLIF(CONCAT_WS(''/'', o.[TotalKcal], o.[TotalProteinG], o.[TotalCarbsG], o.[TotalFatG]), N''''), ''-''))
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    INNER JOIN [DietMeals] AS m ON m.[DietPlanId] = p.[Id]
    INNER JOIN [DietMealOptions] AS o ON o.[MealId] = m.[Id]
    ORDER BY u.[Email], m.[Position], o.[Position];

    SELECT CONCAT_WS(''|'', ''item'', u.[Email], m.[Position], o.[Position], i.[Position],
        f.[Name], i.[Quantity], i.[Kcal], i.[ProteinG], i.[CarbsG], i.[FatG], i.[FiberG])
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    INNER JOIN [DietMeals] AS m ON m.[DietPlanId] = p.[Id]
    INNER JOIN [DietMealOptions] AS o ON o.[MealId] = m.[Id]
    INNER JOIN [DietMealItems] AS i ON i.[MealOptionId] = o.[Id]
    INNER JOIN [Foods] AS f ON f.[Id] = i.[FoodId]
    ORDER BY u.[Email], m.[Position], o.[Position], i.[Position];

    SELECT CONCAT_WS(''|'', ''troca'', u.[Email], m.[Position], o.[Position], i.[Position], s.[Position],
        f.[Name], s.[Quantity])
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    INNER JOIN [DietMeals] AS m ON m.[DietPlanId] = p.[Id]
    INNER JOIN [DietMealOptions] AS o ON o.[MealId] = m.[Id]
    INNER JOIN [DietMealItems] AS i ON i.[MealOptionId] = o.[Id]
    INNER JOIN [DietSubstitutions] AS s ON s.[MealItemId] = i.[Id]
    INNER JOIN [Foods] AS f ON f.[Id] = s.[FoodId]
    ORDER BY u.[Email], m.[Position], o.[Position], i.[Position], s.[Position];

    SELECT CONCAT_WS(''|'', ''nota'', u.[Email], n.[Kind], n.[Position], n.[Text])
    FROM [DietNotes] AS n
    INNER JOIN [DietPlans] AS p ON p.[Id] = n.[DietPlanId]
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    ORDER BY u.[Email], n.[Kind], n.[Position];');
ELSE IF COL_LENGTH(N'DietPlans', N'Content') IS NOT NULL
    EXEC(N'SELECT CONCAT_WS(''|'', ''refeicao'', u.[Email], jm.[key], TRIM(JSON_VALUE(jm.[value], ''$.name'')),
        JSON_VALUE(jm.[value], ''$.time''), ISNULL(NULLIF(TRIM(JSON_VALUE(jm.[value], ''$.note'')), N''''), ''-''))
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    CROSS APPLY OPENJSON(p.[Content], ''$.meals'') AS jm
    ORDER BY u.[Email], CAST(jm.[key] AS int);

    SELECT CONCAT_WS(''|'', ''opcao'', u.[Email], jm.[key], jo.[key],
        ISNULL(NULLIF(CONCAT_WS(''/'',
            CAST(JSON_VALUE(jo.[value], ''$.total.kcal'') AS decimal(7, 2)),
            CAST(JSON_VALUE(jo.[value], ''$.total.proteinG'') AS decimal(6, 2)),
            CAST(JSON_VALUE(jo.[value], ''$.total.carbsG'') AS decimal(6, 2)),
            CAST(JSON_VALUE(jo.[value], ''$.total.fatG'') AS decimal(6, 2))), N''''), ''-''))
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    CROSS APPLY OPENJSON(p.[Content], ''$.meals'') AS jm
    CROSS APPLY OPENJSON(jm.[value], ''$.options'') AS jo
    ORDER BY u.[Email], CAST(jm.[key] AS int), CAST(jo.[key] AS int);

    SELECT CONCAT_WS(''|'', ''item'', u.[Email], jm.[key], jo.[key], ji.[key],
        TRIM(JSON_VALUE(ji.[value], ''$.name'')), TRIM(JSON_VALUE(ji.[value], ''$.quantity'')),
        CAST(JSON_VALUE(ji.[value], ''$.kcal'') AS decimal(7, 2)),
        CAST(JSON_VALUE(ji.[value], ''$.proteinG'') AS decimal(6, 2)),
        CAST(JSON_VALUE(ji.[value], ''$.carbsG'') AS decimal(6, 2)),
        CAST(JSON_VALUE(ji.[value], ''$.fatG'') AS decimal(6, 2)),
        CAST(JSON_VALUE(ji.[value], ''$.fiberG'') AS decimal(6, 2)))
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    CROSS APPLY OPENJSON(p.[Content], ''$.meals'') AS jm
    CROSS APPLY OPENJSON(jm.[value], ''$.options'') AS jo
    CROSS APPLY OPENJSON(jo.[value], ''$.items'') AS ji
    ORDER BY u.[Email], CAST(jm.[key] AS int), CAST(jo.[key] AS int), CAST(ji.[key] AS int);

    SELECT CONCAT_WS(''|'', ''troca'', u.[Email], jm.[key], jo.[key], ji.[key], js.[key],
        TRIM(JSON_VALUE(js.[value], ''$.name'')), TRIM(JSON_VALUE(js.[value], ''$.quantity'')))
    FROM [DietPlans] AS p
    INNER JOIN [Users] AS u ON u.[Id] = p.[UserId]
    CROSS APPLY OPENJSON(p.[Content], ''$.meals'') AS jm
    CROSS APPLY OPENJSON(jm.[value], ''$.options'') AS jo
    CROSS APPLY OPENJSON(jo.[value], ''$.items'') AS ji
    CROSS APPLY OPENJSON(ji.[value], ''$.substitutions'') AS js
    ORDER BY u.[Email], CAST(jm.[key] AS int), CAST(jo.[key] AS int), CAST(ji.[key] AS int), CAST(js.[key] AS int);

    SELECT CONCAT_WS(''|'', ''nota'', u.[Email], n.[Kind], n.[Position], n.[Text])
    FROM (
        SELECT p.[UserId], ''Highlight'' AS [Kind], CAST(h.[key] AS int) AS [Position], TRIM(JSON_VALUE(h.[value], ''$.text'')) AS [Text]
        FROM [DietPlans] AS p CROSS APPLY OPENJSON(p.[Content], ''$.highlights'') AS h
        UNION ALL
        SELECT p.[UserId], ''Note'', CAST(o.[key] AS int), TRIM(JSON_VALUE(o.[value], ''$.text''))
        FROM [DietPlans] AS p CROSS APPLY OPENJSON(p.[Content], ''$.notes'') AS o
    ) AS n
    INNER JOIN [Users] AS u ON u.[Id] = n.[UserId]
    ORDER BY u.[Email], n.[Kind], n.[Position];');
