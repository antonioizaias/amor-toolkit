# amor-toolkit

Scripts SQL, scripts de apoio e documentação do Amor. O código fica no `amor-api` e no `amor-app`.

## Onde fica cada coisa

| Pasta | O que guarda | Vai para o git |
|---|---|---|
| `sql/migrations` | Script de cada migration do EF Core e o que desfaz | Sim |
| `sql/dados` | Carga e correção de dados sem informação pessoal | Sim |
| `scripts` | Backup, comparação e troca de banco, conferência da API | Sim |
| `docs` | Guias, como o de deploy na Azure | Sim |
| `infra` | Arquivos de hospedagem | Sim |
| `privado` | Backups `.bacpac`, dietas, histórico do Hevy | Não |
| `sync` | Patches e pacotes temporários das tarefas em andamento | Não |

## Regras

1. Nenhum script, SQL avulso ou artefato fica no `amor-api` ou no `amor-app`. As classes de migration do EF Core continuam no `amor-api`, porque são código.
2. SQL de migration usa o timestamp dela: `20261223193202-notas-exercicios.sql`. O que desfaz termina em `-desfazer.sql`. A ordem dos nomes é a ordem de execução.
3. SQL de dados tem nome em português, com verbo: `importar-exercicios.sql`.
4. Todo SQL pode rodar de novo sem duplicar nada, usa transação e termina com um `SELECT` de conferência.
5. O mesmo arquivo serve para o banco local e o de produção. Rode primeiro no local e faça backup antes de produção.
6. Script já aplicado em produção não é editado. Uma correção é um arquivo novo.
7. Dado pessoal, backup e senha nunca saem de `privado`. Os scripts pedem a senha na hora.

`git clean -fdx` apaga `privado` e `sync`, que não têm cópia no GitHub.
