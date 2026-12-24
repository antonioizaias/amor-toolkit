#!/usr/bin/env bash
# Amor: backup (.bacpac) do banco de produção antes do deploy.
# Pede o login de administrador do servidor na hora; não guarda senha.
set -euo pipefail
[[ $EUID -ne 0 ]] || { echo "Rode sem sudo." >&2; exit 1; }
# sqlpackage é uma ferramenta .NET: aponta para o dotnet do PATH (ex.: brew dotnet@10).
if [[ -z "${DOTNET_ROOT:-}" ]] && command -v dotnet >/dev/null; then
  export DOTNET_ROOT="$(cd "$(dirname "$(readlink -f "$(command -v dotnet)")")" && pwd)"
fi
# Backups ficam em privado/backups, pasta ignorada pelo git.
out_dir="$(cd "$(dirname "$0")/.." && pwd)/privado/backups"
mkdir -p "$out_dir"
out="$out_dir/amor-db-antes-deploy-$(date +%Y-%m-%d-%H%M).bacpac"
read -r -p "Admin do SQL (amor-server): " user
read -r -s -p "Senha: " pass; echo
DOTNET_ROLL_FORWARD=Major sqlpackage /a:Export \
  /ssn:tcp:amor-server.database.windows.net /sdn:amor-db \
  /su:"$user" /sp:"$pass" /tf:"$out"
unset pass
ls -lh "$out"
