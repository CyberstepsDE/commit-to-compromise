CYBERSTEPS GMBH · CLOUD SECURITY WORKSHOP

# From Commit to Compromise

Hack a leaky cloud deployment, then fix it in the pipeline.

A 3-hour hands-on workshop for security interns. Mixed levels welcome: we start from the basics.

<!-- Notes: Welcome. Set the tone: confident, a bit dramatic. In three hours they will break a deliberately leaky cloud storage deployment and then fix it the way real teams do, in code and in the pipeline. Nobody needs prior cloud or DevOps experience. The debrief deck (debrief.md) is for 2:50 only; do not show it now. -->

---

WHY WE ARE HERE

# Three hours. One leaky deployment. You break it, then you fix it.

### Hack
Follow a real attack chain through your own cloud storage and capture four flags.

### Defend
Add security gates to the pipeline and watch it fail on purpose.

### Prove it
Fix every mistake in code, re-run the attack, and watch it fail.

Takeaway: you will not just learn how breaches happen. You will stop one.

<!-- Notes: Frame the three beats: attacker first, defender second, then proof. Say plainly that the environment is deliberately insecure and belongs to each student alone. -->

---

AGENDA

# The next three hours

- 0:00 to 0:45 · The talk: why it matters, key concepts, the lab briefing
- 0:45 to 1:00 · Q&A and mission briefing: create your repo from the template, run one setup step
- 1:00 to 1:15 · Break
- 1:15 to 2:50 · Hands-on: Hack, add gates, Fix, Prove it
- 2:50 to 3:00 · Debrief, then everything is destroyed

<!-- Notes: Walk the timeline once. The environment deploys in about a minute or two, so setup fits inside the briefing window and the break is a real break. Everything is destroyed at the end. -->

---

THE UNCOMFORTABLE TRUTH

# Most breaches are not zero-days

### Credentials
Leaked, stolen or reused logins and keys. The front door, not a window.

### Misconfiguration
Storage left open, roles far too powerful. No exploit needed.

### Supply chain
The tools and pipelines you trust run code you did not write.

Over the last ten years, stolen credentials appeared in almost one in three breaches (31%).

Source: Verizon Data Breach Investigations Report, 2024.

Takeaway: attackers love a door that is already open.

<!-- Notes: Zero-days make headlines, but day-to-day compromise is mostly credentials, misconfiguration and trusted tooling. The 31% figure is from Verizon's 2024 DBIR press release, and it covers the past ten years, not one year. Do not add other statistics. -->

---

CASE 1 · MICROSOFT AI RESEARCH · 2023

# One link exposed a whole storage account

### What happened
Microsoft's AI research division shared open-source AI models through a public GitHub repository. Readers were pointed to a storage link carrying a SAS token, and the token covered the entire storage account, not just the models.

### Why it hurt
The account itself was private, but the token opened it. It allowed full control and was set to expire in 2051. Wiz found 38 TB of additional private data: workstation backups from two employees, with passwords and secret keys, and over 30,000 internal Teams messages. Microsoft said no customer data was exposed.

### The timeline
Token first committed to GitHub in July 2020. Expiry moved to 2051 in October 2021. Reported to Microsoft on 22 June 2023, revoked on 24 June 2023, made public in September 2023.

Source: Wiz Research, September 2023 · Microsoft Security Response Center, September 2023.

<!-- Notes: This is the lead story because it is almost exactly the lab: a long-lived storage token that lived in a repository. Facts from Wiz Research (disclosed 18 September 2023): it was an account SAS token with full control over the whole storage account; first committed 20 July 2020 with an expiry of 5 October 2021, then changed to 6 October 2051; Wiz reported it on 22 June 2023 and Microsoft invalidated it on 24 June. Wiz says the storage account was not directly exposed to the public; the token was the way in. Microsoft's own post says no customer data was exposed and that an employee included the SAS token in a blob store URL in a public GitHub repo. Do not invent more detail. -->

---

CASE 1 · MICROSOFT AI RESEARCH · 2023 · THE LESSON

# Three dials, all turned too far

### Scope
The whole storage account, not just the files meant to be shared.

### Permissions
Full control, not read-only. An attacker could have viewed, deleted and overwritten files, including AI models that other people downloaded. Wiz warned those could have been tampered with.

### Lifetime
Valid until 2051. Azure Storage does not track SAS tokens, so there is no list of them to review.

Afterwards, GitHub expanded its secret scanning to flag SAS tokens with overly permissive expiry or privileges.

Takeaway: scope, permissions, lifetime. You will meet all three again.

Source: Wiz Research, September 2023 · Microsoft Security Response Center, September 2023 · Microsoft Learn, Azure Storage.

<!-- Notes: The tampering point is Wiz's analysis: the models used a file format built on Python's pickle, which can run code, so write access could have meant a supply-chain attack. Wiz did not claim it happened. The "not tracked" point is in Microsoft Learn: the SAS token is generated on the client side and is not tracked by Azure Storage in any way. The GitHub secret scanning change is in Microsoft's own post. Ask the room: what should the three dials have been set to? -->

---

CASE 2 · KEYS IN GIT · TOYOTA 2022 AND UBER 2016

# Keys in repositories, public and private

### Toyota, 2022
A contractor published part of a customer website's source code to a public GitHub repository. It held an access key to a data server with customer email addresses and management numbers. Toyota said 296,019 records may have been exposed between December 2017 and September 2022. It has not confirmed misuse.

### Uber, 2016
An engineer's cloud access key sat in a private GitHub repository. The FTC reported that intruders said they got in with passwords exposed in other breaches, and that Uber did not require multi-factor authentication. They downloaded personal data of millions of riders and drivers.

Takeaway: private is not the same as safe, and git never forgets.

Source: Toyota notice, October 2022 · US FTC, 2018.

<!-- Notes: Toyota's own notice is dated 7 October 2022 (Japanese original); the code was found on 15 September 2022, made private the same day, and the key was changed on 17 September. Toyota said names, phone numbers and card data were not at risk. Uber: the FTC's April 2018 post says intruders used an access key an engineer had posted to a private GitHub repository; it also reports 25.6 million names and email addresses, 22.1 million names and phone numbers, and 607,000 US driver's licence numbers. Uber's earlier 2014 incident involved a key posted publicly on GitHub, per the FTC. -->

---

CASE 3 · CODECOV · 2021

# The pipeline tool that leaked pipeline secrets

### What happened
Attackers modified Codecov's Bash Uploader, a script that customers ran inside their CI pipelines.

### What it did
The altered script sent environment variables, which can hold credentials, tokens and keys, plus git remote details, to a server outside Codecov. It was active between 31 January and 1 April 2021.

### How it was caught
A customer noticed the script's checksum did not match the published one. Codecov told customers to rotate every secret their CI could see.

Takeaway: your pipeline runs other people's code, with your secrets.

Source: Codecov security update, April 2021.

<!-- Notes: This is a supply-chain incident: the victims did nothing wrong except trust a tool in their build. Codecov's own update names the window (31 January to 1 April 2021), the data sent (environment variables and git remote info) and the discovery (a customer's checksum comparison). Link forward: this is why the pipeline itself needs guarding, and why short-lived secrets matter. -->

---

THE PIPELINE

# What is a CI/CD pipeline, and why attackers love it

### What it is
An automated assembly line (continuous integration and delivery). Every commit triggers build, test and deploy, so changes reach the cloud without human hands.

### Why attackers love it
It holds secrets, it has the rights to change production, and it runs third-party code. One foothold reaches the code, the keys and the cloud.

Takeaway: protect the pipeline, and use it to protect everything else.

<!-- Notes: For students new to DevOps, spend a moment here. In the lab they will use GitHub Actions. The pipeline is both the biggest target and our best control point, which is where shift left comes in. -->

---

SHIFT LEFT

# Shift left: catch it early, fix it cheaply

### At the keyboard
A quick edit. Nobody else ever knew.

### In the pipeline
A red build. Nothing ships.

### In production
An incident, rotated secrets, an apology, maybe a headline.

Takeaway: the best place to stop a breach is before it exists.

<!-- Notes: Draw the timeline left to right (write code, commit, pipeline, deploy, production) and the cost curve rising. Deliberately no numbers: popular multipliers for the cost of late fixes are not backed by a primary source, so we do not quote them. -->

---

ANATOMY OF A CLOUD BREACH

# Same route as any intrusion, just in the cloud

### 1 · Recon
Find what is exposed: repos, storage, endpoints.

### 2 · Initial access
A leaked key, a reused password, an open door.

### 3 · Credential access
Grab tokens and secrets lying around.

### 4 · Privilege escalation
Turn what you found into more power than you started with.

### 5 · Data access
Read what matters.

Takeaway: each step needs the one before it. Break the chain anywhere and the attack stops.

Stage names are adapted from the MITRE ATT&CK tactics.

<!-- Notes: Tie back to the case studies: Microsoft is a leaked token that gives direct data access; Codecov is the pipeline as the way in. The lab follows this shape, but do not preview the details. -->

---

KEY CONCEPTS · 1 OF 3

# Storage access, three ways

### SAS token
A signed link that grants limited access to storage: it names the resources, the permissions and the expiry. Whoever holds the link gets the access.

Analogy: a visitor pass that names the rooms you may enter and the day it expires.

### Storage account keys
Two master keys created with every storage account. Each gives full access to all the data in the account, and can sign SAS tokens.

Analogy: the building's master key. It opens every door and keeps working until someone changes the lock.

### Short-lived, on-demand SAS
A SAS created at the moment it is needed, for one job, with a short expiry, instead of one stored in advance. Microsoft recommends the user delegation kind, which is secured with Entra credentials rather than the account key.

Analogy: a ticket printed at the door for this visit only, instead of a pass kept in a drawer.

Source: Microsoft Learn, Azure Storage documentation.

<!-- Notes: SAS stands for Shared Access Signature. Keep it conceptual: scope, permissions, expiry. Do not show what one looks like. Microsoft Learn: account keys give full access to the account data and can generate SAS tokens; a user delegation SAS is secured with Microsoft Entra credentials and is the recommended kind. -->

---

KEY CONCEPTS · 2 OF 3

# How secrets leak

### Secrets in git history
Git remembers every commit. Deleting a secret in a later commit removes it from today's files, not from the past.

Analogy: deleting a message you already forwarded. The copies are still out there.

### Terraform state contains secrets
The file where Terraform records what it built, including the values it was given. It can hold secrets in plain text, so it must be treated as sensitive.

Analogy: a builder's logbook that lists every room and also every key cut for it.

Source: HashiCorp Terraform documentation on sensitive data in state.

<!-- Notes: For history: anyone who cloned the repo has the whole past. HashiCorp's docs say state can contain sensitive values in plain text and that marking a value sensitive only hides it from output, not from the file. Ask: where would you keep a logbook like that? -->

---

KEY CONCEPTS · 3 OF 3

# Who can see what

### Public blob access
A setting that lets anyone on the internet read a container's files with no login and no token. It is off by default, and Microsoft recommends keeping it off.

Analogy: a notice pinned in a shop window. Anyone walking past can read it.

### Least privilege and RBAC
Role-based access control (RBAC) grants permissions through roles at a chosen scope. Least privilege means only what the job needs, on the smallest scope. Where you can, switch shared-key access off so the master keys cannot be used at all.

Analogy: a hospital badge opens the ward you work on, not every ward.

Source: Microsoft Learn, Azure Storage documentation.

<!-- Notes: Microsoft Learn: by default anonymous access to blob data is never permitted unless explicitly enabled, and Microsoft recommends disabling it for all storage accounts. It also says shared key access should be disabled if not required. -->

---

THE TWO SCANNERS

# Two scanners, two kinds of mistakes

### gitleaks
Looks for secrets in code and git history: passwords, API keys, tokens.

Catches a key or token committed long ago, even if it was later "deleted".

Not designed for: insecure infrastructure settings.

### Checkov
Looks for misconfigurations in infrastructure code such as Terraform, before anything is deployed.

Catches storage that allows public access and other weak settings.

Not designed for: hunting through old commits.

Takeaway: run both as pipeline gates. A red build is the system doing its job.

<!-- Notes: gitleaks is an open-source secret scanner that can scan git history and run in CI. Checkov is an open-source policy-as-code scanner for infrastructure as code, backed by Palo Alto Networks' Prisma Cloud. Students will add both in the lab and watch the pipeline fail. -->

---

DEFENCE PRINCIPLES

# Five principles to design by

### 1 · No long-lived secrets
Prefer short-lived credentials created on demand.

### 2 · Least privilege
Minimum rights, smallest scope, shortest time.

### 3 · Private by default
Nothing is public or open until there is a reason.

### 4 · Policy as code
Rules are enforced by the pipeline, not by memory.

### 5 · Assume breach
Design so one slip does not become a disaster, and keep logs so you can see it.

<!-- Notes: Map each principle back to a case study out loud: Microsoft (long-lived, over-broad token), Toyota and Uber (secrets in git), Codecov (pipeline secrets, assume breach). Do not list the lab's specific fixes. -->

---

YOUR MISSION

# Follow the chain

### Flag 1 · Leak
Where did a secret slip out?

### Flag 2 · Recon
What does it open?

### Flag 3 · Takeover
How far can it go?

### Flag 4 · Bonus
Keep your eyes open.

Each link opens the next. The bonus is for the sharp-eyed.

<!-- Notes: This is the whole map and no more. Do not say what the leak is, what the recon finds, or how the takeover works. The chain is Leak, Recon, Takeover, plus a bonus flag. -->

---

THE LAB

# Your own cloud storage, full of classic mistakes

### What you get
Your own Azure storage account (blob storage) with data in it, some of it meant to stay private.

### How it is built
Deployed with Terraform from your own GitHub repo, with a GitHub Actions pipeline. Setup takes a minute or two.

### The catch
It is deliberately full of classic mistakes. Finding them is the job.

<!-- Notes: Each student gets a separate storage account, so nobody can break anyone else's. Everything is destroyed at the end. -->

---

THE PLAN

# Five phases, attacker first

### 1 · Deploy
Create your repo from the template and run one setup step before the hands-on.

### 2 · Hack
Follow the chain and capture four flags.

### 3 · Gates
Add gitleaks and Checkov to the pipeline. Watch it go red.

### 4 · Fix
Correct every mistake in code. Watch it go green.

### 5 · Prove it
Re-run the attack. It must fail.

<!-- Notes: Phase 1 happens in the 0:45 to 1:00 briefing window (confirm timing with the lab owner); phases 2 to 5 fill the 1:15 to 2:50 hands-on block. The debrief follows at 2:50 and then everything is destroyed. -->

---

RULES OF ENGAGEMENT

# Play hard, play fair

### Only your own resource group
Everything you touch lives in your own environment.

### Never another student's
If you see something that is not yours, stop and tell the instructor.

### Everything is destroyed afterwards
Nothing here is permanent, so explore freely inside the lines.

### Authorised systems only
These techniques are for learning. Use them only on systems you are authorised to test. Without permission, it can be a crime.

<!-- Notes: Read this slowly and make it a clear contract. Ethics and authorisation are part of the job, not an afterthought. -->

---

QUESTIONS

# Questions?

The concepts, the case studies, the lab plan: ask now.

After this, you start building.

<!-- Notes: Leave real time here; this is the 0:45 to 1:00 Q&A window. -->

---

MISSION BRIEFING

# Your next 30 minutes

### 1 · Now, 0:45 to 1:00
Create your own GitHub repo from the template. Run the one setup step. Your storage environment is up in a minute or two.

### 2 · Break, 1:00 to 1:15
Stretch, eat, step away from the screen.

### 3 · Back at 1:15
Hands-on begins. If your setup failed or looks stuck, tell the instructor before the break ends.

Takeaway: bring your attacker mindset. See you at 1:15.

<!-- Notes: Hand out the template link and walk everyone through creating the repo and the setup step live. Check that every student's environment is up before releasing the break. -->
