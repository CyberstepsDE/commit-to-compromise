#!/usr/bin/env bash
# =============================================================================
#  seed.sh: plants the "incident" in YOUR environment.
#
#  Run it ONCE, after `terraform apply` (scripts/setup.sh does both for you).
#  It plays the part of the Acme platform team:
#    1. uploads Acme's data into your storage account
#    2. mints a SAS token for the backup container
#    3. rewrites THIS repo's git history: a careless commit leaks that token,
#       then a "cleanup" commit deletes the file (but history remembers).
#
#  Everything it plants is generated for you, at random. Nothing in this repo
#  is a real secret, and nothing here works against anyone else's environment.
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INFRA="$ROOT/infra"
cd "$ROOT"

die() { echo "ERROR: $*" >&2; exit 1; }

for tool in az terraform git openssl; do
  command -v "$tool" >/dev/null || die "'$tool' is not installed."
done
az account show >/dev/null 2>&1 || die "Not logged in. Run: az login --use-device-code"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "Run this inside your git repository."
git diff --cached --quiet || die "You have staged changes. Commit or unstage them first."
[ -f "$INFRA/terraform.tfstate" ] || die "No Terraform state found. Run 'terraform apply' in infra/ first."
if git log --format=%s | grep -qF "nightly state backup job"; then
  die "Already seeded. Your incident is planted; go and find it."
fi

ACCT="$(terraform -chdir="$INFRA" output -raw storage_account_name)"
RG="$(terraform -chdir="$INFRA" output -raw resource_group)"
[ -n "$ACCT" ] && [ -n "$RG" ] || die "Could not read Terraform outputs."

# Credentials for the seeding only (kept in the environment, never on a command line).
export AZURE_STORAGE_ACCOUNT="$ACCT"
AZURE_STORAGE_KEY="$(az storage account keys list -g "$RG" -n "$ACCT" --query '[0].value' -o tsv)"
export AZURE_STORAGE_KEY

# GNU date (Linux, Codespaces) and BSD date (macOS) disagree on syntax.
date_utc() { # $1 = day offset like +2 or -9, $2 = strftime format
  if date -u -d "$1 days" +"$2" >/dev/null 2>&1; then date -u -d "$1 days" +"$2"
  else date -u -v"${1}d" +"$2"; fi
}

flag() { echo "FLAG{$1-$(openssl rand -hex 4)}"; }
F1="$(flag history)"
F2="$(flag recon)"
F3="$(flag takeover)"
F4="$(flag public)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ---- 1. Acme's data ---------------------------------------------------------
cat > "$TMP/customers.csv" <<EOF
id,name,email,country,iban,plan,notes
1001,Lena Fischer,lena.fischer@example.com,DE,DE89370400440532013000,Business,
1002,Omar Haddad,omar.haddad@example.com,FR,FR1420041010050500013M02606,Starter,
1003,Priya Nair,priya.nair@example.com,GB,GB82WEST12345698765432,Business,late payer
1004,Tomas Silva,tomas.silva@example.com,PT,PT50000201231234567890154,Starter,
1005,Ingrid Berg,ingrid.berg@example.com,SE,SE4550000000058398257466,Enterprise,
1006,Wei Zhang,wei.zhang@example.com,NL,NL91ABNA0417164300,Business,
1007,Chloe Martin,chloe.martin@example.com,FR,FR1420041010050500013M02606,Starter,
1008,Jonas Keller,jonas.keller@example.com,DE,DE89370400440532013000,Business,
1009,Amara Okafor,amara.okafor@example.com,GB,GB82WEST12345698765432,Starter,
1010,Mateo Rossi,mateo.rossi@example.com,IT,IT60X0542811101000000123456,Business,
1011,Sofia Novak,sofia.novak@example.com,CZ,CZ6508000000192000145399,Starter,
1012,Yusuf Demir,yusuf.demir@example.com,DE,DE89370400440532013000,Enterprise,
9999,Acme Holdings (VIP),cfo@example.com,DE,DE89370400440532013000,Enterprise,internal: $F3
EOF

cat > "$TMP/ops-notes.txt" <<EOF
Acme platform team: ops notes
- Terraform state is backed up nightly into this container.
- TODO: move the backup job to a proper identity. Sam says "later".
- Break-glass check: $F2
EOF

cat > "$TMP/partner-pricing.txt" <<EOF
Acme partner price list (for partners only!)
Starter: 9 EUR / seat. Business: 24 EUR / seat. Enterprise: ask us.
Partner code: $F4
EOF

up() { # container, blob name, local file
  az storage blob upload --container-name "$1" --name "$2" --file "$3" \
    --overwrite --only-show-errors -o none
}
echo "Uploading Acme's data ..."
up customers     customers.csv        "$TMP/customers.csv"
up tfstate       ops-notes.txt        "$TMP/ops-notes.txt"
up public-assets partner-pricing.txt  "$TMP/partner-pricing.txt"
up tfstate       terraform.tfstate    "$INFRA/terraform.tfstate"   # your REAL state file

# ---- 2. The token the backup job will use ------------------------------------
# A SAS on the backup container only: read + list. (It expires on its own in two
# days, so it cannot outlive the workshop. Acme's real one would not have.)
SAS="$(az storage container generate-sas --name tfstate --permissions rl \
        --expiry "$(date_utc +2 '%Y-%m-%dT%H:%MZ')" --https-only -o tsv)"

# ---- 3. The careless commit, then the "cleanup" ------------------------------
intern() {
  export GIT_AUTHOR_NAME="Sam Intern"  GIT_AUTHOR_EMAIL="sam.intern@acme.example"
  export GIT_COMMITTER_NAME="Sam Intern" GIT_COMMITTER_EMAIL="sam.intern@acme.example"
  export GIT_AUTHOR_DATE="$1" GIT_COMMITTER_DATE="$1"
}

mkdir -p ops
cat > ops/backup.env <<EOF
# Nightly Terraform-state backup job. Owner: sam.intern
# TODO: move this to a secret store before the security review
# $F1
BACKUP_URL="https://$ACCT.blob.core.windows.net/tfstate?$SAS"
EOF
git add ops/backup.env
( intern "$(date_utc -9 '%Y-%m-%dT10:14:00Z')"; git commit -q -m "ops: add nightly state backup job" )

git rm -q ops/backup.env
printf '\n# local ops credentials\nops/*.env\n' >> .gitignore
git add .gitignore
( intern "$(date_utc -8 '%Y-%m-%dT09:02:00Z')"; git commit -q -m "remove credentials from repo" )

cat <<EOF

Done. Acme's incident is planted in your repo and your storage account.

You are now the attacker. You have your repo and a terminal.
  - Hunt for the first flag in this repo's history.
  - Do NOT use 'az' or your Azure login for the attack: a real attacker
    would not have them. Stick to git, curl and what you find.
  - Flags look like FLAG{...}. There are four.

Open docs/GUIDE.md when you are ready for hints.
EOF
