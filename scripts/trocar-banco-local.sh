#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -ne 0 ]] || { echo "Rode sem sudo." >&2; exit 1; }

container="${SQL_CONTAINER:-amor-sqlserver}"
port="${SQL_PORT:-1433}"
copy="amor-db-$(date +%Y%m%d%H%M%S)"
backup="/var/opt/mssql/data/amor-db-local-antes-troca-$(date +%Y%m%d%H%M%S).bak"
backups="$(cd "$(dirname "$0")/.." && pwd)/privado/backups"

file="${1:-$(ls -t "$backups"/*.bacpac 2>/dev/null | head -1 || true)}"
[[ -f "$file" ]] || { echo "Nenhum .bacpac encontrado. Rode antes: bash scripts/backup-prod.sh" >&2; exit 1; }

if [[ -z "${DOTNET_ROOT:-}" ]] && command -v dotnet >/dev/null; then
  export DOTNET_ROOT="$(cd "$(dirname "$(readlink -f "$(command -v dotnet)")")" && pwd)"
fi

sql() {
  docker exec "$container" sh -c \
    'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" exec /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C -b -r 1 -f 65001 -h -1 -W "$@"' \
    sqlcmd "$@"
}

summary() {
  sql -d "$1" -Q "SET NOCOUNT ON;
    SELECT CONCAT('  migrations: ', COUNT(*), ', ate ', MAX([MigrationId])) FROM [__EFMigrationsHistory];
    SELECT CONCAT('  usuarios: ', (SELECT COUNT(*) FROM [Users]), ', exercicios: ', (SELECT COUNT(*) FROM [Exercises]),
      ', rotinas: ', (SELECT COUNT(*) FROM [Routines]), ', treinos: ', (SELECT COUNT(*) FROM [Workouts]),
      ', itens de lista: ', (SELECT COUNT(*) FROM [ListItems]));"
}

echo "Arquivo de produção: $(basename "$file")"
drop_copy() { sql -Q "IF DB_ID(N'$copy') IS NOT NULL DROP DATABASE [$copy];" || true; }
trap drop_copy EXIT

echo "Importando em $copy (o amor-db continua como está)..."
password="$(docker exec "$container" printenv MSSQL_SA_PASSWORD)"
DOTNET_ROLL_FORWARD=Major sqlpackage /a:Import /tsn:"localhost,$port" /tdn:"$copy" \
  /tu:sa /tp:"$password" /ttsc:True /sf:"$file"
unset password

echo; echo "Banco local de hoje (amor-db):"; summary amor-db || echo "  não existe"
echo "Cópia de produção ($copy):"; summary "$copy"
echo; echo "Pare a API no Rider. O amor-db local será apagado e a cópia assume o nome dele."
read -r -p "Digite EXCLUIR para continuar: " answer
[[ "$answer" == EXCLUIR ]] || { echo "Nada foi trocado: o amor-db continua como estava."; exit 1; }

sql -Q "IF DB_ID(N'amor-db') IS NOT NULL BACKUP DATABASE [amor-db] TO DISK = N'$backup' WITH INIT, COMPRESSION;"
sql -Q "SET NOCOUNT ON;
  IF DB_ID(N'amor-db') IS NOT NULL
  BEGIN
    ALTER DATABASE [amor-db] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [amor-db];
  END;
  ALTER DATABASE [$copy] MODIFY NAME = [amor-db];"
echo; echo "Pronto. Banco local (amor-db):"; summary amor-db
echo "O banco apagado ficou guardado no container, em $backup"
