# Deploy na Azure

Conferido em 23/12/2026 contra o código, o workflow, o backup de produção das 03:22 e a documentação da Microsoft.
O portal da Azure não foi aberto nessa revisão: o que depende dele está marcado com **conferir no portal**.

- [Como está hoje](#como-está-hoje)
- [Publicar uma versão nova](#publicar-uma-versão-nova)
- [Se der errado](#se-der-errado)
- [Antes de 13/01: fim do teste grátis](#antes-de-1301-fim-do-teste-grátis)
- [Recriar em outra conta](#recriar-em-outra-conta)
- [Segurança pendente](#segurança-pendente)
- [Problemas comuns](#problemas-comuns)
- [Portal em português](#portal-em-português)

## Como está hoje

| O quê | Valor |
|---|---|
| Conta | Azure teste grátis (US$ 200 por 30 dias), criada em 14/12/2026 |
| Região | Chile Central, em tudo |
| Banco | `amor-db`, camada Standard S1, no servidor `amor-server.database.windows.net` |
| Usuário da API no banco | `app` (usuário contido, só existe dentro do `amor-db`) |
| API | App Service Linux, plano B1, .NET 10 |
| Endereço da API | `https://amor-etfabacsh3cfd6bk.chilecentral-01.azurewebsites.net` |
| Deploy da API | GitHub Actions, a cada push na `main` (`.github/workflows/ci-cd.yml`) |
| Migrations | Por script, rodado à mão com o admin. A API não altera o banco ao subir |
| Endereço usado pelo app | `_prodApiUrl` em `amor-app/lib/core/config/env.dart` |

Nome do grupo de recursos, nome do plano e se o **Always On** está ligado: **conferir no portal**.

## Publicar uma versão nova

A ordem é banco, API e app. A API nova precisa das colunas novas, e o app novo precisa da API nova. Por isso a
migration tem que funcionar também com a API antiga, que continua no ar até o deploy terminar.

Os comandos rodam dentro de `amor-toolkit`, menos o `dotnet ef` e o `git push`, que rodam dentro de `amor-api`.

### 1. Backup

```bash
bash scripts/backup-prod.sh
```

Pede o login de administrador do SQL e grava um `.bacpac` em `privado/backups`, que o git ignora. O arquivo tem
os dados de vocês dois, inclusive a dieta: não mande para lugar nenhum. Se a conexão for recusada, libere o IP do Mac
em **SQL server** → **Security** → **Networking**.

### 2. Banco

Pule este passo se a versão não tem migration nova.

Dentro de `amor-api`, com a última migration que já está em produção no lugar de `<ultima-em-producao>`:

```bash
dotnet ef migrations script <ultima-em-producao> --idempotent \
  --project src/Amor.Infrastructure \
  --startup-project src/Amor.Api \
  -o ../amor-toolkit/sql/migrations/<timestamp>-<assunto>.sql
```

O script só aplica o que falta. Leia antes de rodar e procure por `DROP`. Depois rode no DataGrip, conectado ao `amor-db`
de produção com o login de administrador. O Query editor do portal não serve, porque não aceita `GO`.

Para rodar pelo `sqlcmd` do container do banco local:

```bash
docker cp sql/migrations/<timestamp>-<assunto>.sql amor-sqlserver:/tmp/migrations.sql
docker exec -it -u 0 amor-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S tcp:amor-server.database.windows.net,1433 -U <admin> -d amor-db \
  -b -I -f 65001 -i /tmp/migrations.sql
```

O `-b` para no primeiro erro. O `-I` é obrigatório: sem ele, o índice filtrado de `Exercises.Code` faz o script falhar.

Confira se a última migration é a mais nova da pasta `src/Amor.Infrastructure/Persistence/Migrations`:

```sql
SELECT COUNT(*) AS Total, MAX([MigrationId]) AS Ultima FROM [__EFMigrationsHistory];
```

Em 23/12/2026 são 19, até `20261223050401_AddDietDays`. Se o script der erro, pare aqui e não faça o push.

Script que insere dados e depende da API nova (por exemplo, valores novos de enum) roda depois do passo 3, não aqui.

### 3. API

Faça o commit e o push na `main`. O GitHub Actions compila, testa, confere a formatação e publica sozinho. Se um teste
ou o `dotnet format --verify-no-changes` falhar, nada é publicado. Acompanhe em **Actions** → **CI/CD**.

A versão nova leva uns 4 minutos para entrar e a primeira chamada pode responder 502.

### 4. Conferir

```bash
bash scripts/verificar-api.sh https://amor-etfabacsh3cfd6bk.chilecentral-01.azurewebsites.net
```

Pede a conta de administrador do app e testa saúde, banco, login e as rotas principais, só com leitura. Precisa do `jq`.

### 5. App

Com a API conferida, faça o push do `amor-app` e instale nos dois celulares.

### 6. Limpar

Faça o commit do script no `amor-toolkit`. Guarde o `.bacpac` até a versão nova passar alguns dias sem problema.

## Se der errado

**A API nova está com erro.** No GitHub, em **Actions** → **CI/CD**, abra a última execução boa e use
**Re-run all jobs**: ela recompila e publica aquele commit. Vale para execuções de até 30 dias. Serve quando a
migration só acrescentou coisas; se ela apagou ou renomeou algo, a API antiga também vai falhar.

**O banco ficou errado.** A Azure guarda backups automáticos de 7 dias por padrão. No banco, use **Restore** e escolha
um horário antes do script. A restauração cria outro banco no mesmo servidor, sem mexer no atual:

1. Restaure com o nome `amor-db-restaurado`, na mesma camada do atual, e confira os dados.
2. Pare o Web App.
3. Conectado ao banco `master` como administrador, troque os nomes:

   ```sql
   ALTER DATABASE [amor-db] MODIFY NAME = [amor-db-com-erro];
   ALTER DATABASE [amor-db-restaurado] MODIFY NAME = [amor-db];
   ```

4. Inicie o Web App. O que foi gravado depois do horário escolhido fica só no banco com erro.
5. Apague o `amor-db-com-erro` quando não precisar mais. Enquanto existirem, os dois são cobrados.

O `.bacpac` é a segunda opção. Importar exige um banco novo e outra senha para o usuário `app`
(veja [Importar o banco](#3-importar-o-banco)).

## Antes de 13/01: fim do teste grátis

O teste acaba 30 dias depois da criação, por volta de 13/01/2027. A data exata está em **Subscriptions**
(**conferir no portal**). Nesse dia a Azure desativa a assinatura e todos os serviços: a API sai do ar e o app fica só com
a cópia offline. A documentação consultada não diz por quanto tempo os dados ficam guardados, então trate como perda.

Preços de tabela em Chile Central, em dólar e sem impostos, consultados em 23/12/2026 na
[API pública de preços](https://learn.microsoft.com/rest/api/cost-management/retail-prices/azure-retail-prices):

| Combinação | Banco/mês | Web App B1/mês | Total/mês |
|---|---|---|---|
| Hoje: S1 (20 DTU) | US$ 41,21 | US$ 17,37 | US$ 58,58 |
| S0 (10 DTU) | US$ 20,61 | US$ 17,37 | US$ 37,98 |
| Basic (5 DTU, até 2 GB) | US$ 6,86 | US$ 17,37 | US$ 24,23 |

### Caminho recomendado: manter a conta e baixar o banco para Basic

Nada muda de endereço, então o app não precisa ser alterado.

1. Faça um backup com `backup-prod.sh`.
2. No `amor-db`, em **Settings** → **Compute + storage**, escolha **Basic** e aplique. A conexão cai por instantes no fim
   da troca, e a API já tenta de novo sozinha.
3. Use o app por alguns dias. Se ficar lento, suba para S0 na mesma tela. Fazer isso agora, com o crédito pagando,
   deixa tempo para decidir.
4. Em **Subscriptions** → a assinatura → **Upgrade subscription**. O crédito que sobrou continua valendo até completar os
   30 dias.
5. Em **Cost Management** → **Budgets**, crie um orçamento mensal com alerta por e-mail. Depois do upgrade não existe
   mais o limite que protege contra cobrança, e o orçamento só avisa, não desliga nada.

### Alternativas

- **Banco gratuito** (100 mil vCore-segundos e 32 GB por mês): economiza os US$ 6,86 do Basic, mas pausa depois de
  15 minutos sem uso, e a primeira tela depois da pausa espera o banco acordar. Também não tem SLA. A Azure não converte
  nem restaura um banco existente para essa oferta: seria preciso criar um vazio e importar o `.bacpac`, caminho que não
  foi testado.
- **Conta nova de teste**: ganha pouco e custa trabalho, porque muda o endereço da API e obriga a reinstalar o app.
  O teste grátis é para clientes novos, então pode ser recusado.
- **Sair da Azure**: assunto separado, ainda sem decisão. O ponto de partida é o mesmo `.bacpac`.

## Recriar em outra conta

Só é necessário se a conta atual for perdida ou trocada. Reserve um período em que ninguém use o app: o que for gravado
na API antiga depois do backup não vai para a nova.

### 1. Preparar

1. Pare o Web App antigo, se ele ainda existir, e só então rode o `backup-prod.sh`.
2. Se ainda tiver acesso ao Web App antigo, abra **Settings** → **Environment variables** e use **Advanced edit** nas
   abas **App settings** e **Connection strings** para ver tudo de uma vez. São segredos: copie direto para um
   gerenciador de senhas, nunca para um arquivo do projeto.
3. Na assinatura nova, confira o status **Active**. Em **Settings** → **Resource providers**, registre `Microsoft.Sql` e
   `Microsoft.Web` se estiverem como **NotRegistered**.
4. Crie um grupo de recursos em Chile Central. Em dezembro de 2026, Brazil South recusou o banco por falta de capacidade
   e East US 2 estava com cota zero de B1.

### 2. Criar o servidor SQL

1. Pesquise **SQL servers** → **Create**. Crie só o servidor: o banco nasce na importação.
2. Nome único no mundo todo, região Chile Central, **Use SQL authentication** e um login de administrador que não seja
   `sa` nem `admin`. Guarde a senha no gerenciador.
3. Em **Networking**, marque **Allow Azure services and resources to access this server**, para a API conectar.
4. Com o servidor criado, em **Security** → **Networking**, adicione o IP do Mac.

### 3. Importar o banco

```bash
export DOTNET_ROOT="$(dirname "$(readlink -f "$(command -v dotnet)")")"
printf 'Senha do admin: '; read -rs SQL_PASS; echo
DOTNET_ROLL_FORWARD=Major sqlpackage /a:Import \
  /tsn:tcp:<servidor>.database.windows.net /tdn:amor-db \
  /tu:<admin> /tp:"$SQL_PASS" \
  /sf:privado/backups/<arquivo>.bacpac \
  /p:DatabaseEdition=Basic /p:DatabaseServiceObjective=Basic
unset SQL_PASS
```

O usuário `app` vem no arquivo com os papéis, mas a senha não vem: a importação cria uma aleatória. Conectado ao `amor-db`
novo como administrador, defina outra (evite `;` e aspas) e tire a permissão de alterar tabelas, que a API não usa:

```sql
ALTER USER [app] WITH PASSWORD = '<senha-da-aplicacao>';
ALTER ROLE db_ddladmin DROP MEMBER [app];

SELECT COUNT(*) AS Total, MAX([MigrationId]) AS Ultima FROM [__EFMigrationsHistory];
```

A connection string da API fica assim:

```
Server=tcp:<servidor>.database.windows.net,1433;Initial Catalog=amor-db;User ID=app;Password=<senha-da-aplicacao>;Encrypt=True;TrustServerCertificate=False;Connection Timeout=60;
```

### 4. Criar o Web App

**App Services** → **Create** → **Web App**:

- **Publish** Code, **Runtime stack** .NET 10 (LTS), **Operating System** Linux, região Chile Central.
- Plano **Basic B1**. O F1 é gratuito, mas tem 60 minutos de CPU por dia e não tem Always On.
- **Database**: nada. **Deployment**: GitHub Actions desabilitado, porque o workflow já está no repositório.
- **Monitoring**: Application Insights **No**.

Depois, em **Settings** → **Configuration** → **General settings**:

| Opção | Valor |
|---|---|
| SCM Basic Auth Publishing Credentials | On (o deploy usa o publish profile) |
| FTP Basic Auth Publishing Credentials | Off |
| FTP state | Disabled |
| HTTPS Only | On |
| Minimum TLS version | 1.2 |
| Always On | On (desligado, a API sai da memória após 20 minutos sem uso) |

Em **Monitoring** → **Health check**, use o caminho `/health/live`.

### 5. Variáveis de ambiente

Em **Settings** → **Environment variables** → **App settings**:

| Nome | Valor |
|---|---|
| `ASPNETCORE_ENVIRONMENT` | `Production` |
| `ASPNETCORE_FORWARDEDHEADERS_ENABLED` | `true`. Sem ela, o limite de tentativas de login trata todo mundo como um IP só |
| `Jwt__SigningKey` | Saída de `openssl rand -base64 48`, com no mínimo 32 caracteres e diferente da local |
| `Email__Host` | `smtp.gmail.com`. Sem ela, a API não envia e-mail |
| `Email__Port` | `587` |
| `Email__Username` | O Gmail que envia |
| `Email__Password` | A senha de app de 16 letras, não a senha normal |
| `Email__FromAddress` | O mesmo Gmail |
| `Alerts__Discord__WebhookUrl` | URL do webhook. Opcional: sem ela, não há avisos de erro |

Em **Connection strings**:

| Nome | Valor | Tipo |
|---|---|---|
| `DefaultConnection` | A connection string do passo 3 | `SQLAzure` |

Clique em **Apply** na janela e de novo na página. A API reinicia.

**Não crie** `Database__MigrateOnStartup` nem `Swagger__Enabled`: o padrão das duas em produção é desligado.

Trocar a `Jwt__SigningKey` não desloga ninguém. O token de acesso dura 15 minutos e o app o renova com o refresh token, que
está no banco importado.

**Senha de app do Gmail:** ligue a verificação em duas etapas em <https://myaccount.google.com/security>, crie a senha em
<https://myaccount.google.com/apppasswords> e copie sem espaços.

**Webhook do Discord:** no canal, **Editar canal** → **Integrações** → **Webhooks** → **Novo webhook** → **Copiar URL**. Quem
tiver a URL consegue postar no canal. Se vazar, apague o webhook e crie outro. O mesmo erro só é avisado de novo depois
de 10 minutos.

### 6. GitHub

1. No Web App, **Overview** → **Download publish profile**. Copie o conteúdo e apague o arquivo: ele permite publicar na
   sua API.
2. No repositório `amor-api`, em **Settings** → **Secrets and variables** → **Actions**, atualize o secret
   `AZURE_WEBAPP_PUBLISH_PROFILE` com o conteúdo e a variável `AZURE_WEBAPP_NAME` com o nome do Web App, sem `https://`.
3. Em **Actions** → **CI/CD** → **Run workflow**, publique a `main` sem precisar de commit.

### 7. Trocar os endereços

| Onde | O que trocar |
|---|---|
| `amor-app/lib/core/config/env.dart` | `_prodApiUrl`, com o endereço do **Overview** do Web App |
| `amor-toolkit/scripts/backup-prod.sh` | `amor-server`, na pergunta do login e no `/ssn` |
| `amor-toolkit/scripts/comparar-local-azure.sh` | `azure_server` e o nome na pergunta do login |

Rode o `verificar-api.sh` com o endereço novo, faça o push do app e instale nos dois celulares. Quem ficar com o app antigo
continua chamando o endereço antigo.

Só apague os recursos antigos depois de alguns dias usando os novos. Apagar o servidor SQL apaga também os backups
automáticos, sem volta.

## Segurança pendente

Situação em 23/12/2026:

- **O Swagger está aberto em produção.** Apague `Swagger__Enabled` em **Environment variables** e confira se `/swagger` e
  `/openapi/v1.json` deixaram de responder 200.
- **O usuário `app` ainda pode alterar tabelas.** Confira se `Database__MigrateOnStartup` não está `true` e rode no
  `amor-db`, como administrador:

  ```sql
  ALTER ROLE db_ddladmin DROP MEMBER [app];
  ```

- **IP do Mac no firewall do SQL.** Remova em **Security** → **Networking** quando não for usar o DataGrip nem os scripts.

Melhorias possíveis, sem urgência: trocar o publish profile por login federado (OIDC) e a senha do banco por Managed Identity.

## Problemas comuns

### No deploy e em uso

| Sintoma | Causa provável |
|---|---|
| O workflow falha antes do deploy | Teste ou formatação. Rode `dotnet test` e `dotnet format` localmente |
| O deploy falha com 401 | `SCM Basic Auth Publishing Credentials` desligado, ou publish profile antigo |
| O deploy publica no lugar errado ou não acha o app | `AZURE_WEBAPP_NAME` diferente do nome do Web App |
| 502 logo depois do deploy | A API ainda está subindo. Espere uns minutos |
| A API não sobe e o log cita `Jwt` ou `SigningKey` | `Jwt__SigningKey` ausente ou com menos de 32 caracteres |
| A API não sobe e o log cita `DefaultConnection` | Connection string ausente ou com outro nome |
| `/health/live` responde e `/health/ready` não | Banco: firewall sem **Allow Azure services**, senha do `app` errada ou nome do banco diferente |
| Erro 500 com `Invalid column name` no log | A API nova subiu antes da migration. Rode o script do passo 2 |
| O código de recuperar senha não chega | Variáveis `Email__*` ou senha de app revogada. Confira o spam |
| Tudo parou por volta de 13/01 | A assinatura foi desativada. Faça o upgrade: os recursos voltam |

Os logs ficam no Web App, em **Monitoring** → **Log stream**. Sem acesso ao portal, os erros também chegam no Discord.

### Na criação dos recursos

| Mensagem | O que fazer |
|---|---|
| "No subscriptions found" ou botão **Create** desabilitado | Falta uma assinatura ativa |
| "The subscription is not registered to use namespace..." | Registre `Microsoft.Sql` e `Microsoft.Web` |
| "Current Limit (B1 ...): 0", "quota" ou "capacity" | Sem cota ou capacidade na região. Tente outra, com banco e API na mesma |
| "RequestDisallowedByAzure" | A assinatura só aceita algumas regiões: veja **Policy** → **Assignments** → "Allowed resource deployment regions" |
| "Name already taken" | Nomes de servidor SQL e Web App são globais. Acrescente algo seu |
| A criação começa e falha | **Resource groups** → o grupo → **Deployments** → o que falhou → **Error details** |

## Portal em português

O guia usa os nomes em inglês. Para o portal ficar igual: engrenagem no canto superior direito → **Idioma + região** →
**English**. A tradução pode variar um pouco:

| Inglês | Português |
|---|---|
| Subscriptions / Upgrade subscription | Assinaturas / Atualizar assinatura |
| Resource providers / Register | Provedores de recursos / Registrar |
| Resource groups / Create / Review + create | Grupos de recursos / Criar / Examinar + criar |
| SQL servers / Use SQL authentication | Servidores SQL / Usar autenticação SQL |
| Compute + storage / Restore | Computação + armazenamento / Restaurar |
| Security / Networking | Segurança / Rede |
| Allow Azure services and resources to access this server | Permitir que serviços e recursos do Azure acessem este servidor |
| Query editor | Editor de consultas |
| App Services / Web App | Serviços de Aplicativos / Aplicativo Web |
| Publish: Code / Runtime stack / Operating System | Publicar: Código / Pilha de runtime / Sistema operacional |
| Configuration / General settings | Configuração / Configurações gerais |
| SCM Basic Auth Publishing Credentials | Credenciais de publicação de autenticação básica do SCM |
| HTTPS Only / Minimum TLS version | Somente HTTPS / Versão mínima do TLS |
| Environment variables / App settings / Connection strings | Variáveis de ambiente / Configurações de aplicativo / Cadeias de conexão |
| Apply / Advanced edit | Aplicar / Edição avançada |
| Download publish profile | Baixar perfil de publicação |
| Health check / Log stream / Deployments | Verificação de integridade / Fluxo de log / Implantações |
| Cost Management / Budgets | Gerenciamento de Custos / Orçamentos |

## Fontes

- [Fim do teste grátis](https://learn.microsoft.com/azure/cost-management-billing/manage/avoid-charges-free-account) e
  [upgrade da assinatura](https://learn.microsoft.com/azure/cost-management-billing/manage/upgrade-azure-subscription)
- [Limites das camadas DTU](https://learn.microsoft.com/azure/azure-sql/database/resource-limits-dtu-single-databases) e
  [troca de camada](https://learn.microsoft.com/azure/azure-sql/database/scale-resources)
- [Backups automáticos e restauração](https://learn.microsoft.com/azure/azure-sql/database/automated-backups-overview)
- [Banco gratuito](https://learn.microsoft.com/azure/azure-sql/database/free-tier)
- [Importar com SqlPackage](https://learn.microsoft.com/sql/tools/sqlpackage/sqlpackage-import)
- [Configurações do App Service](https://learn.microsoft.com/azure/app-service/configure-common) e
  [deploy pelo GitHub Actions](https://learn.microsoft.com/azure/app-service/deploy-github-actions)
