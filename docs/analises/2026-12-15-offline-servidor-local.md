# App 100% offline + servidor só na rede de casa: análise

_15/12/2026. Só análise, nada foi alterado._

## Resumo
São **duas ideias diferentes** que vale separar:

1. **App offline-first** (funciona sem internet e sincroniza ao abrir): é uma boa direção, e o Treino já vai por esse caminho. O custo está nos **conflitos** das listas compartilhadas.
2. **Servidor só na LAN de casa**: aqui está a parte fraca. Resolve o custo da nuvem, mas cria problemas novos: dados velhos fora de casa, servidor 24/7, backup, HTTPS em rede local e SQL Server em hardware caseiro.

**Recomendação:** não amarre a sincronização à rede de casa. Se quiser sair da nuvem, use o servidor em casa **com acesso remoto via Tailscale** (sem abrir portas). Assim os celulares sincronizam de qualquer lugar. O offline-first deve crescer por feature (treino → dieta/peso → listas por último), e não num "big bang".

## 1. Só sincronizar na rede de casa
- **Vocês moram juntos?** Se sim, a defasagem é de no máximo um dia, o que é aceitável para peso, dieta e treino. Se não, a Lane só veria seus dados quando fosse à sua casa, e o "ver os dados do outro" (o centro do app) perde o sentido.
- **Listas compartilhadas são o pior caso.** Lista de compras se usa no mercado, fora de casa, muitas vezes com os dois mexendo. Sem sincronizar na rua, um marca "comprei leite" e o outro não vê, e os dois compram.
- Recuperar senha por e-mail e o login num celular novo só funcionariam em casa.
- **Detectar "estou em casa"** não é trivial. Ler o nome do Wi-Fi exige permissão de localização no Android e no iOS. O mais simples é tentar o servidor com timeout curto.

## 2. Conflitos de sync (custo real do offline-first)
- **Hoje:** listas usam `Version` + 409 (concorrência otimista *online*). Isso não serve offline, porque depois de horas sem rede todo envio daria 409.
- **Treino e rotinas** já usam "última edição vence" por `updatedAt` e id gerado no app. Funciona porque cada pessoa só edita o que é seu.
- **Listas offline precisam de outra estratégia:** operações por item (adicionar, marcar, editar, apagar), com id gerado no app, *tombstones* (apagado marcado, não removido) e regra por campo. Por exemplo, "marcado" vence "desmarcado"? Editar e apagar ao mesmo tempo resulta em quê? Isso muda o contrato da API (o app antigo continua mandando `Version`, então é preciso manter os dois caminhos durante a transição).
- **Relógio do celular:** "última edição vence" usa a hora do aparelho. Um relógio errado vence sempre. A API já rejeita data mais de 5 min no futuro, o que ajuda.
- **Sincronização incremental:** "sincronizar tudo ao abrir" precisa de um `GET ...?since=` por recurso, senão cada abertura baixa tudo. Os volumes são pequenos, mas o hub já hoje trava esperando a sync.
- **Armazenamento local:** hoje o cache está no `flutter_secure_storage` (Keychain/Keystore), que não foi feito para dados e escreve devagar. Offline de verdade, com fila de escrita para várias features, pede `drift` (SQLite). É dependência nova e muito código gerado, mas aqui se justifica.

**Esforço estimado (palpite, não medido):** treino/rotinas já desenhados (fase 2 em andamento); dieta e peso são simples (dado de uma pessoa, "última edição vence"), ~1 a 2 dias cada; listas compartilhadas offline com mescla, ~1 semana entre API, app e testes; migrar o cache para SQLite, ~2 a 3 dias. Total: algumas semanas, mais um tempo longo de correção de bugs de sync, que são os mais difíceis de reproduzir.

## 3. Servidor 24/7 em casa
| Opção | Prós | Contras |
|---|---|---|
| **Mac (Apollo)** | já tem tudo | dorme, reinicia em update, é seu computador de trabalho; SQL Server em Apple Silicon só via Docker com emulação x86 (lento, não suportado) |
| **Raspberry Pi** | barato, gasta ~5 W | **SQL Server não roda em ARM**. O Azure SQL Edge (que rodava) perdeu o suporte a ARM e foi descontinuado. Exigiria trocar para PostgreSQL/SQLite: novo provider do EF e migrations refeitas. Cartão SD corrompe |
| **Mini PC x86 usado** (N100 etc.) | roda o mesmo Docker/SQL Server Express de hoje; ~10 W | compra do hardware; você vira o administrador |

Em qualquer caso:
- **Energia e internet:** a luz cai, o roteador reinicia. Precisa de nobreak pequeno e de tudo subindo sozinho (Docker com `restart: unless-stopped`).
- **Backup fora de casa é obrigatório.** Hoje o único backup já foi um `.bacpac` num Mac. Um disco que morre em casa apaga o histórico de vocês dois. É preciso backup diário automático para nuvem (Blob/Drive) e testar a restauração.
- **IP:** reservar IP fixo no DHCP do roteador. Se o roteador da operadora trocar, o app perde o servidor.
- **HTTPS na LAN:** Android 9+ e iOS (ATS) bloqueiam HTTP puro por padrão. Liberar *cleartext* no app é uma brecha (senha e JWT trafegando abertos no Wi-Fi). Certificado válido para IP local é chato de obter, mas o Tailscale resolve.
- **Segurança:** não abrir porta no roteador. No Brasil o CGNAT costuma até impedir isso.

## 4. Acesso remoto sem abrir portas
| Opção | Como fica | Prós | Contras |
|---|---|---|---|
| **Tailscale** (recomendado) | app Tailscale nos 2 celulares + servidor; a API fica só na rede privada | grátis (Personal: até 6 usuários, aparelhos ilimitados); HTTPS com MagicDNS; nada exposto na internet; funciona fora de casa | a Lane precisa instalar e manter a VPN ligada; no iOS ocupa o slot de VPN; se a VPN cair, o app parece offline |
| **Cloudflare Tunnel** | API pública com domínio próprio, saída do servidor para a Cloudflare | sem app extra nos celulares; HTTPS automático | precisa de domínio (~US$10/ano); a API fica exposta à internet (a segurança depende do seu login/lockout) |
| **Só LAN** (sua ideia) | — | mais simples de rede | todos os problemas da seção 1 |

## 5. Comparar com continuar na nuvem
- O trial atual acaba por volta de 13/01. O banco S1 + B1 em Chile Central custa bem acima do gratuito.
- **Azure for Students** (banco gratuito + F1) já funcionou para vocês e custa zero. Os limites são cold start e cota diária de CPU do F1, mas para 2 usuários costuma bastar.
- Servidor em casa troca **dinheiro por tempo seu de manutenção** e risco de perder dados. Para 2 usuários, a nuvem gratuita ou barata quase sempre sai mais barata no total.

## Recomendação, em ordem
1. **Hospedagem:** voltar para a Students (gratuita) antes do fim do trial. Se ela falhar de novo, o plano B é o mini PC x86 + Tailscale, não a LAN pura nem o Raspberry.
2. **Offline-first incremental**, independente de onde o servidor está: concluir treino/rotinas (já desenhado), depois peso e dieta com "última edição vence", e por último as listas compartilhadas, com operações por item. Leitura offline já existe (cache).
3. Se for para o offline de verdade, migrar o cache para SQLite (`drift`) numa fase dedicada, com o seu ok (dependência nova).

## Perguntas que mudam a resposta
- Você e a Lane moram juntos? (decide se "só em casa" é tolerável para peso/dieta)
- O objetivo principal é **custo** ou **usar sem internet** (academia, mercado)? Se for custo, a Students resolve. Se for uso sem internet, offline-first resolve com qualquer servidor.

Fontes: [Tailscale – preços (Personal)](https://tailscale.com/pricing?plan=personal) · [Azure SQL Edge – notas de versão / fim do ARM](https://learn.microsoft.com/en-us/azure/azure-sql-edge/release-notes) · [Directions on Microsoft: SQL Edge retira suporte a ARM](https://www.directionsonmicrosoft.com/reports/sql-edge-retires-support-for-arm-no-notice/)
