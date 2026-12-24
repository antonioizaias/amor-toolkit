#!/usr/bin/env bash
# Grava (ou substitui) a dieta de uma pessoa na amor-api a partir de um arquivo JSON.
#
# Uso:
#   scripts/import-diet.sh caminho/da/dieta.json https://endereco-da-api
#   (ou defina AMOR_API_URL; local: http://localhost:5051)
#
# Pede o e-mail e a senha de quem é dona da dieta (cada pessoa grava só a sua), faz login e envia
# PUT /api/v1/diets/me. Rodar de novo com o mesmo arquivo não duplica nada: o plano é substituído inteiro.
# O JSON segue o contrato DietPlanContent (src/Amor.Application/Diets/DietContracts.cs).
#
# Os dados de dieta são pessoais: mantenha o arquivo em privado/dieta, que o git ignora.
set -euo pipefail

file="${1:?Informe o arquivo JSON da dieta.}"
api="${2:-${AMOR_API_URL:?Informe a URL da API (2º argumento ou AMOR_API_URL).}}"
api="${api%/}"

[[ -f "$file" ]] || { echo "Arquivo não encontrado: $file" >&2; exit 1; }

read -r -p "E-mail: " email
read -r -s -p "Senha: " password
echo

# Escapa aspas e barras invertidas para montar o JSON do login.
json_escape() { local s=${1//\\/\\\\}; s=${s//\"/\\\"}; printf '%s' "$s"; }
login_body=$(printf '{"email":"%s","password":"%s"}' "$(json_escape "$email")" "$(json_escape "$password")")
token=$(curl -sS --fail-with-body -X POST "$api/api/v1/auth/login" \
  -H 'Content-Type: application/json' --data-binary @- <<<"$login_body" \
  | sed -nE 's/.*"accessToken":"([^"]+)".*/\1/p')
unset password login_body

[[ -n "$token" ]] || { echo "Login falhou." >&2; exit 1; }

status=$(curl -sS -o /tmp/amor-diet-response.json -w '%{http_code}' -X PUT "$api/api/v1/diets/me" \
  -H "Authorization: Bearer $token" -H 'Content-Type: application/json' --data-binary "@$file")

if [[ "$status" == "200" ]]; then
  echo "Dieta salva (HTTP 200)."
else
  echo "A API respondeu HTTP $status:" >&2
  cat /tmp/amor-diet-response.json >&2
  echo >&2
  exit 1
fi
rm -f /tmp/amor-diet-response.json
