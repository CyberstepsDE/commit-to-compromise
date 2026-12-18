# Commit to Compromise

A hands-on cloud-security and DevSecOps lab. You inherit a cloud storage
deployment that the "Acme" platform team shipped in a hurry — no review, no
scanning. First you **break it**: follow a real attack chain and capture four
flags. Then you **fix it** the way real teams do: add security gates to the
pipeline, correct every mistake in code, and prove the attack no longer works.

> ⚠️ **This lab is deliberately insecure.** It is for authorised training only,
> inside your own environment. These techniques are a crime against systems you
> do not have permission to test. Everything here is torn down at the end.

---

## What you need

- An **Azure** login with access to a resource group named `<yourprefix>-sec-rg`
  (your instructor creates it and gives you access). On your own
  subscription, set `create_resource_group = true` in `terraform.tfvars` and
  Terraform creates it for you.
- **Terraform** ≥ 1.5, the **Azure CLI** (`az`), **git** and **openssl**.
  All of these are preinstalled in Azure Cloud Shell if you'd rather not set up
  a laptop.

Sign in once:

```bash
az login --use-device-code
```

## Phase 1 · Deploy

```bash
cp infra/terraform.tfvars.example infra/terraform.tfvars
# edit infra/terraform.tfvars and set your prefix (2-11 lowercase letters/digits)
./scripts/setup.sh
```

On Windows (cmd or PowerShell), run `scripts\setup.cmd` instead. It needs
[Git for Windows](https://git-scm.com/download/win), whose Git Bash runs the
seeding step.

`setup.sh` builds your storage account and plants the incident (about a minute
or two). When it finishes, **you are the attacker**.

## The five phases

| Phase | What you do | How |
|------|-------------|-----|
| **1 · Deploy** | Build your environment and plant the incident | `./scripts/setup.sh` |
| **2 · Hack** | Follow the chain, capture four flags | `git`, `curl`, and your eyes — no `az` |
| **3 · Gates** | Turn on gitleaks + Checkov in the pipeline | edit `.github/workflows/`, watch CI go red |
| **4 · Fix** | Rotate the key, close every hole in code | rotate keys, set `hardened = true`, `terraform apply`; baseline the secret; CI goes green |
| **5 · Prove it** | Re-run the attack | it must fail |

## Your mission (Phase 2)

Four flags, each `FLAG{...}`. Each one leads to the next:

1. **Leak** — where did a secret slip out?
2. **Recon** — what does it open?
3. **Takeover** — how far can it go?
4. **Bonus** — keep your eyes open.

Play the attacker: a real one wouldn't have your Azure login, so stick to `git`,
`curl`, and whatever you find. Stuck? Hints are in [`docs/GUIDE.md`](docs/GUIDE.md).

## Slides

The workshop deck (presenter material, on Gamma):
<https://gamma.app/docs/bud7eu2df1w2t7f>

The talk runs first; the debrief cards at the end are marked "show at 2:50".

## Rules of engagement

- Only ever touch **your own** resource group.
- If you can see something that isn't yours, **stop and tell the instructor**.
- Everything is destroyed afterwards — explore freely inside the lines.

## Repo layout

```
infra/      Terraform: the storage account and its containers (the hardened toggle lives here)
scripts/    setup.sh (deploy + seed) and seed.sh (plants the incident)
docs/       GUIDE.md — hints for the hunt and the fix
.github/    the CI pipeline and its security gates
.gitleaks.toml / .gitleaksignore   secret-scanning config for the pipeline
```

## Tear down

When you're done, remove everything you created:

```bash
terraform -chdir=infra destroy
```

---

*A Cybersteps GmbH security workshop.*
