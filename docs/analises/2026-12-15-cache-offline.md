# Cache offline do amor-app: análise e recomendação

_15/12/2026. Só análise, nada implementado._

## Como está hoje
- Nada é salvo no aparelho além da sessão (`flutter_secure_storage`, `TokenStorage`).
- Hub: `homeOverviewProvider` busca `users/me`, `couples/me` e `lists?pageSize=100` (só resumos). O hub trava até isso chegar (mudança ainda sem commit em `home_page.dart`).
- Cada lista (`SharedListController`) busca na hora que abre: `lists?type=X&pageSize=1` + `lists/{id}` + `users/me` + `couples/me`. Ou seja, `me` e `couple` são buscados de novo em cada tela.
- Escritas são otimistas com rollback, e a API usa `version` (409) para conflito.
- `weights_api.dart` existe, mas não há tela.

## Recomendação (a mais simples que resolve)
1. **Leitura com cache, escrita só online.** Stale-while-revalidate: mostra o que está salvo na hora e atualiza em segundo plano. Sem fila de escrita offline nesta fase; offline, marcar/adicionar mostra o toast de erro que já existe.
2. **Primeira sincronização:** o hub só trava quando não há cache (primeiro login ou depois de sair). Nessa primeira vez, baixa tudo: `me`, `couple`, resumos e as 3 listas completas. Nas próximas aberturas o hub abre na hora, com a barra fina enquanto atualiza.
   - Contraponto: se o hub continuar travando em toda abertura, o cache não ajuda o hub em nada.
3. **Armazenamento:** `shared_preferences` (`SharedPreferencesAsync`, pacote oficial do Flutter), um JSON por chave: `cache.v1.<userId>.me`, `.couple`, `.lists`, `.list.<type>`. Os dados são poucos (alguns KB), sem consultas: banco é exagero.
4. **Onde muda no código:**
   - novo `lib/core/cache/local_cache.dart` (get/put/clear, prefixo por usuário e versão do esquema; JSON inválido = descarta);
   - `home_overview.dart` e `shared_list_repository.dart`: ler do cache, buscar da API e salvar;
   - `shared_list_controller.dart`: `build` devolve o cache e dispara a atualização; depois de cada escrita bem-sucedida, salva o estado novo;
   - `home_page.dart`: `loading` passa a ser "sem cache e carregando";
   - `auth_repository.dart`: `logout` e sessão expirada apagam o cache;
   - `pubspec.yaml`: + `shared_preferences`; testes do cache e do controller.
   - Nenhuma mudança na API.
5. **Por usuário/casal:** chave com o `userId` de quem está logado. Tudo é do casal, mas um celular só tem uma conta por vez; o prefixo evita mostrar dados de outra conta se o logout falhar no meio.
6. **Segurança:** `shared_preferences` não é criptografado (fica na área privada do app). Para reduzir o risco:
   - salvar só o que as telas usam (nome/apelido, sexo para a cor, nomes do casal, data de início). Não salvar e-mail, nascimento, telefone, peso;
   - Android: o manifesto não define `allowBackup`, então o padrão é `true` e o cache vai para o backup do Google. Sugiro excluir o arquivo do backup (mudança de configuração, precisa do seu ok);
   - limpar tudo no logout.

## Alternativas avaliadas
| Opção | Prós | Contras |
|---|---|---|
| shared_preferences (recomendada) | oficial, simples, rápida para poucos KB | sem criptografia |
| flutter_secure_storage (já instalada) | zero dependência nova, criptografado | Keychain/Keystore não são feitos para dados; no iOS sobrevive à desinstalação; escrita mais lenta a cada toque |
| drift (SQLite) | consultas, fila offline, migrações | muito código gerado e esquema para ~4 JSONs; só vale com escrita offline |
| hive_ce / isar | rápidos | hive original abandonado (hive_ce é fork); isar com manutenção incerta |
| cache HTTP no dio | quase sem código | a API não manda ETag/Cache-Control; escritas não atualizam o cache; não conversa com o estado do Riverpod |
| persistência offline do Riverpod 3 | integrada aos providers | ainda experimental |

## Riscos
- Dado velho na tela por alguns segundos (mudança do outro celular). Mitigação: atualiza ao abrir e no pull-to-refresh.
- Mudança nos modelos quebra o JSON salvo. Mitigação: versão no prefixo e descarte em erro de leitura.
- Escrita offline fica para uma fase 2, com drift e fila usando `version`/409. Só vale se for uma necessidade real.
