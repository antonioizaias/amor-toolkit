#!/usr/bin/env bash
# Amor: compara o banco local (Docker) com o de produção na Azure. Só leitura nos dois.
# Roda as mesmas consultas (comparar/estrutura.sql e comparar/dados.sql) nos dois bancos e mostra o diff:
#   1. estrutura: compatibilidade, collation, migrations, colunas, índices, chaves estrangeiras e CHECKs;
#   2. dieta de cada pessoa, item a item (das tabelas novas ou do JSON antigo, no mesmo formato);
#   3. todas as tabelas, registro por registro (fora sessões de login, códigos de senha e datas de criação/alteração).
#      Mostra só o nome das colunas diferentes, nunca os valores.
# O resultado também fica em privado/comparacao-local-azure.txt.
# Pede o login de administrador da Azure na hora; não guarda senha. O IP do Mac precisa estar liberado no firewall.
set -euo pipefail
[[ $EUID -ne 0 ]] || { echo "Rode sem sudo." >&2; exit 1; }

here="$(cd "$(dirname "$0")" && pwd)"
container=amor-sqlserver
local_db="${DB_NAME:-amor-db}"
azure_server=amor-server.database.windows.net
azure_db=amor-db
report="$(cd "$here/.." && pwd)/privado/comparacao-local-azure.txt"

read -r -p "Admin do SQL (amor-server): " user
read -r -s -p "Senha: " pass; echo

work="$(mktemp -d)"
trap 'rm -rf "$work"; docker exec -u 0 "$container" rm -rf /tmp/comparar >/dev/null 2>&1 || true' EXIT

# O sqlcmd usado é o de dentro do container do banco local, para os dois bancos.
docker exec -u 0 "$container" rm -rf /tmp/comparar
docker cp "$here/comparar" "$container:/tmp/comparar" >/dev/null
docker exec -u 0 "$container" chmod -R a+rX /tmp/comparar

# $1 = local|azure, $2 = arquivo .sql. Senha do local: variável do container; da Azure: pela entrada padrão.
run() {
  local args=(-b -r 1 -f 65001 -h -1 -y 4000 -i "/tmp/comparar/$2")
  if [[ $1 == local ]]; then
    docker exec -i "$container" sh -c \
      'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" exec /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C "$@"' \
      sqlcmd -d "$local_db" "${args[@]}"
  else
    printf '%s\n' "$pass" | docker exec -i "$container" sh -c \
      'IFS= read -r SQLCMDPASSWORD; export SQLCMDPASSWORD; exec /opt/mssql-tools18/bin/sqlcmd "$@"' \
      sqlcmd -S "tcp:$azure_server,1433" -U "$user" -d "$azure_db" "${args[@]}"
  fi | sed -e 's/[[:space:]]*$//' -e '/^$/d'
}

for target in local azure; do
  echo "Lendo $target..."
  run "$target" estrutura.sql > "$work/$target-estrutura.txt"
  run "$target" dados.sql > "$work/$target-dados.txt"
  grep -v '^linhas|' "$work/$target-dados.txt" > "$work/$target-dieta.txt" || true
  run "$target" registros.sql > "$work/$target-registros.txt"
done
unset pass

{
date '+Comparação de %d/%m/%Y %H:%M'
differences=0
compare() {
  local title=$1 name=$2
  printf '\n== %s\n' "$title"
  if diff -u -L "local ($local_db)" -L "azure ($azure_db)" "$work/local-$name.txt" "$work/azure-$name.txt"; then
    echo "Iguais."
  else
    differences=1
  fi
}

compare "Estrutura (- só no local, + só na Azure)" estrutura
compare "Dieta de cada pessoa, item a item (- só no local, + só na Azure)" dieta

printf '\n== Todas as tabelas, registro por registro\n'
printf '%-26s %7s %7s %12s %12s %11s\n' "Tabela" "local" "azure" "so no local" "so na azure" "diferentes"
touch "$work/detalhes.txt"
awk -F'|' -v details="$work/detalhes.txt" -f "$here/comparar/registros.awk" \
  "$work/local-registros.txt" "$work/azure-registros.txt" | sort
if [[ -s "$work/detalhes.txt" ]]; then
  differences=1
  printf '\n== Registros diferentes (tabela|o que muda|nome|id)\n'
  sed 's/^x|//' "$work/detalhes.txt" | sort
fi

echo
if [[ $differences -eq 0 ]]; then
  echo "Tudo igual nos dois bancos."
else
  echo "Há diferenças (veja acima)."
fi
} | tee "$report"
