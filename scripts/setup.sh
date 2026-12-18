#!/usr/bin/env bash
# =============================================================================
#  setup.sh - Phase 1. Builds your environment and plants the incident.
#
#    ./scripts/setup.sh
#
#  It runs `terraform apply` (creates your storage account), then seed.sh
#  (uploads Acme's data, mints the token, writes the leaky git history).
#  Run it once, before the hands-on. Takes a minute or two.
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INFRA="$ROOT/infra"

die() { echo "ERROR: $*" >&2; exit 1; }

command -v terraform >/dev/null || die "'terraform' is not installed."
command -v az >/dev/null || die "'az' is not installed."
az account show >/dev/null 2>&1 || die "Not logged in. Run: az login --use-device-code"

[ -f "$INFRA/terraform.tfvars" ] || die "Create infra/terraform.tfvars first (copy terraform.tfvars.example and set your prefix)."

# Terraform needs to know which subscription to use.
export ARM_SUBSCRIPTION_ID="${ARM_SUBSCRIPTION_ID:-$(az account show --query id -o tsv)}"

echo "==> Phase 1: terraform apply"
terraform -chdir="$INFRA" init -input=false
terraform -chdir="$INFRA" apply -input=false -auto-approve

echo "==> Planting the incident"
"$ROOT/scripts/seed.sh"

echo
echo "Done. Your environment is live and the incident is planted."
echo "You are the attacker now. Open docs/GUIDE.md and hunt the four flags."
