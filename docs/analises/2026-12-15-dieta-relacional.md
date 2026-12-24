# Dieta: trocar o JSON de `DietPlans.Content` por tabelas relacionais

Análise de 15/12. Nada foi implementado.

## O que existe hoje

- `DietPlans`: `Id`, `UserId` (único, FK para `Users`, cascade), `Content` nvarchar(max) com o plano inteiro em JSON, `CreatedAt`, `UpdatedAt`.
- API: `GET /api/v1/diets/me`, `PUT /api/v1/diets/me` (substitui o plano inteiro), `GET /api/v1/diets/partner`. O serviço só serializa/desserializa o `DietPlanContent`.
- App: modelos freezed (`DietPlanResponse > DietPlan > DietMeal > DietMealOption > DietItem > DietSubstitution`), cópia local `diet.me`/`diet.partner`, e o estado do dia (`diet.day`) guarda as marcações por **posição** (`refeição-opção-item`) e zera quando o `updatedAt` muda.
- Volume real: Neto tem 4 refeições, 7 opções, 31 itens, 82 trocas; Lane tem 3, 6, 23, 75. Uns 130 registros por pessoa.
- Precedente no próprio projeto: as rotinas do Treino já são relacionais (`Routines > RoutineExercises > RoutineSets`), com o mesmo padrão "substitui inteiro".

## Opinião sincera

Concordo com a mudança, mas por motivos um pouco diferentes de "JSON em banco relacional não faz sentido". Guardar um documento que é sempre lido e gravado inteiro é um padrão legítimo, e hoje funciona. O problema real é outro:

1. **Inconsistência com o resto do projeto.** Treino é relacional, dieta não. Quem abre o banco vê dois jeitos de fazer a mesma coisa.
2. **O banco não protege nada.** Não há tipo, tamanho, obrigatoriedade nem posição garantidos pelo SQL; só a validação da API. Um `UPDATE` manual no Content pode quebrar o app.
3. **Não dá para consultar nem editar por partes** sem escrever JSON na mão (ex.: "quais refeições têm frango", "trocar só a quantidade do arroz").
4. **Bloqueia o próximo passo natural:** registrar no servidor o que foi comido (histórico de adesão) precisa apontar para um item com id, coisa que o JSON não oferece.

O que **não** muda para quem usa o app: nada. Por isso sugiro manter o contrato da API exatamente igual. Aí a "mudança grande" deixa de ser grande: ela fica só no banco e na API, e o app, o cache e os modelos freezed não precisam mudar uma linha.

## As três opções

| | Manter JSON | Normalizar a hierarquia (recomendado) | Normalizar + catálogo de alimentos |
|---|---|---|---|
| Esforço | zero | médio, só API e banco | alto, API, banco e app |
| Integridade no banco | nenhuma | tipos, tamanhos, FKs, ordem | total |
| Consultas e edição por partes | ruins | boas | boas |
| Base para histórico do que foi comido | não | sim (ids de item) | sim |
| Macros calculadas automaticamente | não | não | sim, mas exige gramas numéricas e tabela nutricional (TACO) |
| Risco na produção | nenhum | migrar ~260 registros (baixo, com backup) | alto |

Sobre o **catálogo de alimentos**: não recomendo agora. As quantidades são texto livre do nutricionista ("2 fatias · 40 g", "¾ un · 56 g"), as macros de um mesmo alimento mudam com a quantidade (3 dos alimentos já aparecem com quantidades diferentes em cada dieta), e as trocas nem têm macros. Um catálogo só se paga se vocês quiserem que o app calcule macros sozinho ou montar dieta dentro do app. É outra feature, e a tabela normalizada abaixo não impede de fazer depois (bastaria uma coluna `FoodId` opcional).

## Esquema proposto

Todas as tabelas com `Id uniqueidentifier` (gerado pela API, como no Treino), `Position int` para preservar a ordem e índice único `(Pai, Position)`. Delete em cascata do pai para os filhos.

```
DietPlans            Id, UserId (FK Users, único), CreatedAt, UpdatedAt
DietMeals            Id, DietPlanId (FK), Position, Name nvarchar(120), Time time(0), Note nvarchar(500) null
DietMealOptions      Id, DietMealId (FK), Position,
                     TotalKcal decimal(7,2) null, TotalProteinG, TotalCarbsG, TotalFatG decimal(6,2) null
                     (CHECK: os quatro totais todos nulos ou todos preenchidos)
DietItems            Id, DietMealOptionId (FK), Position, Name nvarchar(120), Quantity nvarchar(60),
                     Kcal decimal(7,2), ProteinG, CarbsG, FatG, FiberG decimal(6,2)
DietSubstitutions    Id, DietItemId (FK), Position, Name nvarchar(120), Quantity nvarchar(60)
DietPlanNotes        Id, DietPlanId (FK), Kind tinyint (1 = destaque, 2 = observação), Position, Text nvarchar(500)
```

Decisões a confirmar:

- **Identificação do usuário:** fica no `DietPlans.UserId`, e os filhos chegam no usuário pela cadeia de FKs (como em `Routines`). Repetir `UserId` em cada tabela filha não recomendo: é redundante e pode ficar inconsistente. Se você quer muito poder filtrar `DietItems` por usuário sem join, dá para fazer, mas eu não faria.
- **Uma dieta por usuário** continua (índice único). Histórico de versões do plano (guardar a dieta antiga quando o nutricionista manda outra) não entra agora; se quiser, troca-se o índice único por `IsActive`/`StartsOn`.
- **Destaques e observações** numa tabela só, com `Kind`. Alternativa: duas tabelas iguais. Prefiro uma.
- **Horário** como `time(0)` no banco, mas continua saindo `"HH:mm"` no JSON.

## API

- Mesmos três endpoints, mesmo corpo e mesma resposta. O `PUT` continua substituindo o plano inteiro (apaga os filhos e regrava, numa transação), como as rotinas do Treino.
- Leitura com uma consulta por usuário (`Include` em cadeia com `AsSplitQuery`, ou projeção), ordenando por `Position`. ~130 linhas, sem N+1.
- Opcional e retrocompatível: incluir `id` em refeição, opção, item e troca na resposta. O app atual ignora campos novos. Só vale se formos usar logo (edição por item ou histórico); senão, deixo de fora.
- Endpoints de edição por item (`PATCH /diets/me/items/{id}`) não entram agora: ninguém edita a dieta pelo app hoje.

## App

- Nenhuma mudança se o contrato ficar igual. Cache, `homeSync`, freezed e o estado do dia continuam funcionando.
- Um efeito colateral: depois do deploy, o `updatedAt` só muda se a migração alterar a data. Vou preservar o `UpdatedAt` original, então as marcações do dia no aparelho não zeram.

## Migração dos dados (sem perder as dietas atuais)

Em duas etapas, para ter volta:

**Etapa 1 (este deploy)**
1. Backup `.bacpac` com `artefatos/scripts/backup-prod.sh`.
2. Migration EF `NormalizeDietPlans`: cria as 6 tabelas, torna `Content` anulável e copia os dados com `OPENJSON` direto do `Content` (o Azure SQL suporta; não precisa das senhas nem do `import-diet.sh`). Gerada como script idempotente, rodada à mão como hoje.
3. Consulta de conferência no próprio roteiro: contagem de refeições, opções, itens e trocas por usuário, que tem de bater com 4/7/31/82 (Neto) e 3/6/23/75 (Lane), e soma de kcal por plano.
4. Deploy da API nova, que lê e grava só nas tabelas. Entre o passo 2 e o 4 a API antiga continua lendo o `Content`, que ainda existe: sem janela de erro.
5. Abrir o app e conferir as duas dietas.

Se algo der errado: volta a API anterior (o `Content` continua lá) ou restaura o backup.

**Etapa 2 (próximo deploy, depois de uns dias usando)**
- Migration que apaga a coluna `Content`.

Plano B para os dados: os JSONs de `amor-api/artefatos/dieta/` podem ser regravados pelo `PUT` com o `import-diet.sh` (a da Lane exige o login dela).

## Testes

- Os testes de integração de `DietEndpointsTests` continuam valendo sem mudar o contrato, e viram a rede de segurança da troca.
- Novos: ida e volta do plano completo (o que entra no `PUT` sai igual no `GET`, inclusive ordem e totais nulos), regravação apaga os filhos antigos, e um teste da cópia via `OPENJSON` contra o JSON real.
- `DietPlanTests` (domínio) reescrito para as novas entidades.
- `dotnet build`, `dotnet test`. No app, só `flutter test` para confirmar que nada mudou.

## Arquivos que mudam (só a API)

- `Domain/Diets/DietPlan.cs` (vira agregado com filhos), novas classes no mesmo arquivo ou ao lado.
- `Infrastructure/Persistence/Configurations/DietPlanConfiguration.cs`, `AmorDbContext`/`IAmorDbContext` se precisar de DbSet novo.
- `Application/Diets/DietService.cs` (mapeamento contrato ↔ entidades). `DietContracts.cs` e `DietsController.cs` ficam iguais.
- Migration nova + snapshot. Testes.

Commits em inglês, sem trailers, feitos por você.
