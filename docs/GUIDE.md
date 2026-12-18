# Field guide

Hints for the hunt, and the full fix. Work the hints in order — don't open the
next one until you're genuinely stuck.

---

## Phase 2 · Hack — four flags

You have your repo and a terminal. Play the attacker: **no `az`, no Azure login**
— a real attacker wouldn't have them. Just `git`, `curl`, and what you find.
Flags look like `FLAG{...}`.

### 🚩 Flag 1 · Leak
- Someone "removed" a secret. Cleaning up today's files is not the same as
  cleaning up history.
- `git log` shows every commit; `git log -p` shows what each one changed.
- Look for a commit that *deleted* a file. What was in it?

<details><summary>Bigger hint</summary>

A nightly backup job's config was committed and then deleted. It held a blob URL
with a token. Try `git log -p -- ops/` or `git log --diff-filter=D -p`.
</details>

### 🚩 Flag 2 · Recon
- That URL carries a SAS token — a signed query string that grants limited
  access to storage. What does it open? (A single container.)
- Append the token to the blob URL and `curl` it. List the container first, then
  read the interesting file.

<details><summary>Bigger hint</summary>

List: `curl "https://<account>.blob.core.windows.net/<container>?restype=container&comp=list&<sas>"`
Read: `curl "https://<account>.blob.core.windows.net/<container>/<blob>?<sas>"`
</details>

### 🚩 Flag 3 · Takeover
- The backup container holds a **Terraform state file**. State files are not
  secret-free — Terraform records the values it was given, in plain text.
- Download it and search it for keys. A storage **account key** opens
  *everything*, including containers your SAS never could.

<details><summary>Bigger hint</summary>

Grep the downloaded state for `primary_access_key`. Then use that key to read the
`customers` container (e.g. `az storage blob download --account-key <key> ...` —
the attacker uses the stolen key, not their own login).
</details>

### 🚩 Flag 4 · Bonus
- Not everything needs a token. Some containers are simply open to the world.
- Try reading a blob with **no SAS at all**.

---

## Phase 3 · Gates — make the pipeline catch it

Open [`.github/workflows/security.yml`](../.github/workflows/security.yml), change
`ENABLE_GATES` to `"true"`, commit and push. Watch the **Actions** tab: the run
goes **red**.

- **gitleaks** finds the secret still sitting in your git history.
- **Checkov** finds the insecure storage settings in your Terraform.

A red build is the system doing its job.

---

## Phase 4 · Fix — close every hole

**1. Rotate the leaked credential.** This is the only thing that truly revokes
it — you cannot "un-leak" a secret.

```bash
az storage account keys renew -g <prefix>-sec-rg -n <account> --key key1
az storage account keys renew -g <prefix>-sec-rg -n <account> --key key2
```

**2. Harden the infrastructure.** Open [`infra/variables.tf`](../infra/variables.tf)
and set the `hardened` default to `true`, then apply:

```bash
terraform -chdir=infra apply
```

That forbids public containers and turns off shared-key / SAS auth (Entra ID only).

**3. Baseline the historical leak.** You've rotated it, so it's now worthless.
Record the finding so the gate can pass:

```bash
gitleaks detect --config .gitleaks.toml -v
```

Copy the finding's `Fingerprint` into [`.gitleaksignore`](../.gitleaksignore).

**4. Commit and push.** The Actions run goes **green**.

---

## Phase 5 · Prove it

Re-run your attack:

- The **public container** read fails immediately (`404`/`409`).
- The **SAS** and **account-key** reads fail too — but note: Azure takes a few
  minutes to propagate key and shared-key revocation across its edge. Right after
  the fix they may still work briefly. That is the real world: **you cannot
  instantly un-leak a secret, so assume it was already used.** Wait a few minutes
  and try again.

---

## Tear down

```bash
terraform -chdir=infra destroy
```
