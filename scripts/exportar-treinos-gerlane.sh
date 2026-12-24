#!/usr/bin/env bash
# Amor: guarda em JSON as rotinas, pastas, treinos e notas da Gerlane. Só leitura no banco.
# Uso: ./exportar-treinos-gerlane.sh local|azure
# O arquivo fica em privado/treinos, fora do git. No fim mostra o código que o script do catálogo pede.
set -euo pipefail
[[ $EUID -ne 0 ]] || { echo "Rode sem sudo." >&2; exit 1; }
target="${1:-}"
[[ "$target" == local || "$target" == azure ]] || { echo "Uso: $0 local|azure" >&2; exit 1; }

here="$(cd "$(dirname "$0")" && pwd)"
container=amor-sqlserver
out_dir="$(cd "$here/.." && pwd)/privado/treinos"
out="$out_dir/gerlane-$target-$(date +%Y-%m-%d-%H%M%S).json"
mkdir -p "$out_dir"
tmp="$(mktemp)"
trap 'rm -f "$tmp"; docker exec -u 0 "$container" rm -f /tmp/exportar.sql >/dev/null 2>&1 || true' EXIT

docker cp "$here/exportar/treinos-gerlane.sql" "$container:/tmp/exportar.sql" >/dev/null
docker exec -u 0 "$container" chmod a+r /tmp/exportar.sql

# -y 0 não corta o JSON. Senha do local: variável do container; da Azure: pela entrada padrão.
args=(-b -r 1 -f 65001 -y 0 -i /tmp/exportar.sql)
if [[ "$target" == local ]]; then
  docker exec -i "$container" sh -c \
    'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" exec /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C "$@"' \
    sqlcmd -d "${DB_NAME:-amor-db}" "${args[@]}" > "$tmp"
else
  read -r -p "Admin do SQL (amor-server): " user
  read -r -s -p "Senha: " pass; echo
  printf '%s\n' "$pass" | docker exec -i "$container" sh -c \
    'IFS= read -r SQLCMDPASSWORD; export SQLCMDPASSWORD; exec /opt/mssql-tools18/bin/sqlcmd "$@"' \
    sqlcmd -S "tcp:amor-server.database.windows.net,1433" -U "$user" -d amor-db "${args[@]}" > "$tmp"
  unset pass
fi

jq . "$tmp" > "$out" || { rm -f "$out"; echo "O JSON veio incompleto. Nada foi guardado." >&2; exit 1; }

# O código é recalculado a partir do arquivo: se algo tiver ficado de fora, ele não bate e a exportação falha.
codigo="$(jq -r .Code "$out")"
arquivo="$(jq -r '[(.Folders | length), (.Routines | length), ([.Routines[].Exercises[].Sets[]] | length),
  (.Workouts | length), ([.Workouts[].Exercises[].Sets[]] | length), (.Notes | length)] | map(tostring) | join("-")' "$out")"
[[ "${codigo%-*}" == "$arquivo" ]] || { echo "O arquivo não bate com o banco ($arquivo e $codigo)." >&2; exit 1; }

jq -r '"\(.UserName): \(.Folders | length) pastas, \(.Routines | length) rotinas, \(.Workouts | length) treinos e \(.Notes | length) notas"' "$out"
echo "Guardado em $out"
echo "Código para o script do catálogo: $codigo"
