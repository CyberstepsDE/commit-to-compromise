DEBRIEF · SHOW AT 2:50, AFTER THE HANDS-ON

# How could this have been prevented?

You broke it. You fixed it. Now let us talk about why it was possible, and what would have stopped it.

<!-- Notes: INSTRUCTOR ONLY. Show this deck at 2:50, after the hands-on. Do not show it during the opening talk: it gives away the lab. Allow about ten minutes in the 2:50 to 3:00 debrief slot, so pick the cards you need; cards 8 and 9 are the ones to keep if time is short. -->

---

THE RECAP

# Leak → Recon → Takeover → Bonus

### 1 · Leak
A long-lived SAS token was committed to git, then "removed" in a later commit. It stayed in the history.

### 2 · Recon
That token opened a container holding the Terraform state file, which held secrets in plain text.

### 3 · Takeover
One of those secrets was the storage account's master key: full control, including private customer data the token never covered.

### 4 · Bonus
A container that anyone on the internet could read.

Takeaway: four small mistakes, one big breach. Each one made the next possible.

<!-- Notes: Let students recite the chain in their own words before you click. Then ask: at which step could this have been stopped most cheaply? -->

---

PREVENTION MAP · 1 OF 2

# Steps 1 and 2: the secret and the logbook

| Step | What went wrong | How to prevent it | Which scanner catches it |
| --- | --- | --- | --- |
| 1 · Leak | A SAS token was committed to git, then "removed" | Keep secrets in a vault or in CI secrets, never in code. Add pre-commit hooks and GitHub push protection. Mint short-lived SAS tokens on demand, per request. If one leaks, revoke it: deleting the commit does not un-leak it. | gitleaks catches it. |
| 2 · Recon | Terraform state held secrets in plain text, and the token could reach it | Treat state as a secret. Keep it in a private remote backend with identity-based (Entra) access only. Avoid long-lived keys altogether. | Neither gitleaks nor Checkov catches this one. That is the point. |

Source: Microsoft Learn, Azure Storage documentation · HashiCorp Terraform documentation.

<!-- Notes: Step 2 is the lesson no scanner teaches: the danger was in a file that is not source code. HashiCorp's docs say state can hold sensitive values in plain text and should be treated as sensitive data. Scanner claims for this lab are as defined by the lab owner; confirm them against the actual pipeline run before presenting. -->

---

PREVENTION MAP · 2 OF 2

# Steps 3 and 4: the master key and the open door

| Step | What went wrong | How to prevent it | Which scanner catches it |
| --- | --- | --- | --- |
| 3 · Takeover | A storage account key gave full control of the account | Disable shared-key authentication. Rotate keys. Put a network firewall or private endpoint in front, so a stolen key is useless from the internet. | Checkov catches the shared-key setting. |
| 4 · Bonus | A container was readable by anyone | Block public blob access at the account level, and enforce it with an Azure Policy so nobody can turn it back on. | Checkov catches it. |

Source: Microsoft Learn, Azure Storage documentation.

<!-- Notes: Microsoft Learn says account keys give full access to the account data, that shared key access should be disabled if it is not required, that anonymous access is off by default and should be disabled for all storage accounts, and that rotating keys revokes SAS tokens signed with them. The "Checkov catches" claims are as defined by the lab owner; confirm them against the actual pipeline run. -->

---

DEFENCE IN DEPTH

# Every layer has holes. Stack them so the holes do not line up.

### 1 · Developer habits
No secrets in code, pre-commit hooks, short-lived tokens. Would have stopped step 1, and left no long-lived key for step 2 to hold.

### 2 · Pipeline gates
gitleaks for step 1. Checkov for steps 3 and 4.

### 3 · Platform guardrails
A private backend with Entra-only access for step 2. Shared keys off and a firewall for step 3. Azure Policy against public access for step 4.

### 4 · Detection and response
Stops no step by itself, but sees all four: alerts on unusual key use, bulk reads and new public access, then the response order on the next cards.

Takeaway: step 2 falls only to habits and platform guardrails. Scanners alone are never enough.

<!-- Notes: Swiss-cheese model: every layer has holes, and a breach happens only when the holes line up. Ask each table to say which layer they would invest in first. -->

---

WHAT SCANNERS CAN'T CATCH

# The gaps between the gates

### State-file exposure
The secrets were in a file, not in source code, so a code scanner never saw them.

### Over-trust
A token, a tool or a pipeline trusted more than it should be. A scanner cannot tell you who ought to be allowed.

### Dangerous only in combination
Each mistake looked small alone. Together they formed a chain. A scanner reads one finding at a time.

Takeaway: scanners find known patterns. People and design find the rest.

<!-- Notes: Tie back to the opening case studies: Codecov was over-trust in a pipeline tool; Microsoft's token was dangerous because of scope, permissions and lifetime together. -->

---

IF A TOKEN LEAKS

# Revoke first. Clean up last.

### 1 · Revoke
Make the token useless now. For a SAS signed with an account key, that means rotating the key.

### 2 · Scope
Use logs to see what it touched, when and from where. That is the blast radius.

### 3 · Rotate
Rotate everything it could reach: keys, secrets, anything in the repo or the state.

### 4 · Clean up
Only now scrub the git history. Cleanup tidies up. It does not un-leak a secret.

Takeaway: cleanup is last, not first.

Source: Microsoft Learn, Azure Storage documentation.

<!-- Notes: Microsoft Learn says rotating an account key revokes SAS tokens signed with it, while user delegation SAS tokens are secured with Entra credentials and are not affected by key rotation. Stress the order: the token is still working until step 1 is done, whatever you do to the history. -->

---

DISCUSSION

# Questions for the room

1. Which single control would have broken the most steps of the chain?
2. Is deleting the commit a fix?
3. Who owns this: the developer or the platform team?
4. What would you alert on?
5. Where do you draw the line between developer convenience and security for something like SAS tokens?
6. Which fix would you roll out first in a real company, and why?

<!-- Notes: There is no single right answer. For question 1, candidates include on-demand short-lived tokens (breaks step 1), shared-key authentication off plus identity-based access (breaks steps 2 and 3), and a private backend for state. Let students argue it. For question 2, the answer is no: the secret stays valid and stays in every clone until it is revoked. -->

---

KEY TAKEAWAYS

# What to remember, and where to learn more

### Takeaways
Secrets leak through history, state files and master keys, not just code. Short-lived, least privilege and private by default beat clever detection. Layers beat any single gate. When it leaks: revoke first, clean up last.

### Where to learn more
Wiz Research: 38TB of data accidentally exposed by Microsoft AI researchers (2023). Microsoft Learn, Azure Storage: shared access signatures, account access keys, and anonymous read access. HashiCorp Terraform documentation: sensitive data in state. The gitleaks and Checkov documentation.

<!-- Notes: Close by thanking the room. Remind everyone that everything is destroyed now. Links are in README.md. -->
