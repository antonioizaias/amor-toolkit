#!/usr/bin/env bash
# Amor: confere a API publicada com a conta do administrador. Só leitura (o login cria uma sessão, encerrada no fim).
# Uso: ./verificar-api.sh https://endereco-da-api
set -euo pipefail
base="${1:?Informe o endereço da API}"; base="${base%/}"
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
falhas=0
checar() { # $1 = nome, $2 = esperado, $3 = recebido
  if [[ "$2" == "$3" ]]; then echo "ok    $1 ($3)"; else echo "FALHA $1: esperado $2, veio $3"; falhas=1; fi
}
status() { curl -s -o "$tmp" -w '%{http_code}' --max-time 120 "$@" || true; }

checar "/health/live" 200 "$(status "$base/health/live")"
checar "/health/ready (banco)" 200 "$(status "$base/health/ready")"
checar "admin sem login" 401 "$(status "$base/api/v1/admin/users")"

read -r -p "E-mail do administrador: " email
read -r -s -p "Senha: " senha; echo
codigo="$(printf '%s' "$senha" | jq -Rs --arg e "$email" '{email: $e, password: .}' |
  status -H 'Content-Type: application/json' --data-binary @- "$base/api/v1/auth/login")"
unset senha
checar "login" 200 "$codigo"
[[ "$codigo" == 200 ]] || exit 1
checar "isAdmin" true "$(jq -r .isAdmin "$tmp")"
token="$(jq -r .accessToken "$tmp")"; refresh="$(jq -r .refreshToken "$tmp")"

# O token vai por arquivo de configuração na entrada padrão, para não aparecer na lista de processos.
get() { printf 'header = "Authorization: Bearer %s"\n' "$token" | status -K - "$base$1"; }
for rota in users couples foods audit-logs; do checar "GET /admin/$rota" 200 "$(get "/api/v1/admin/$rota")"; done
for rota in purchases diets/me/days workouts/previous-sets workouts/records exercise-notes; do checar "GET /$rota" 200 "$(get "/api/v1/$rota")"; done

# Pedido inválido de propósito: nada é gravado. Só a API da terceira fase conhece "position" e a cita entre os erros.
codigo="$(printf 'header = "Authorization: Bearer %s"\n' "$token" | status -K - -X PUT -H 'Content-Type: application/json' \
  -d '{"title":"","exercises":[],"position":-1}' "$base/api/v1/routines/11111111-1111-1111-1111-111111111111")"
checar "rotina inválida é recusada" 400 "$codigo"
checar "versão nova (ordem das rotinas)" true "$(jq -r '[.errors // {} | keys[] | ascii_downcase] | index("position") != null' "$tmp")"

checar "logout" 204 "$(jq -n --arg r "$refresh" '{refreshToken: $r}' |
  status -H 'Content-Type: application/json' --data-binary @- "$base/api/v1/auth/logout")"
exit "$falhas"
