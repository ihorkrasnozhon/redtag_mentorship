# Homework 3 — RedTag Consulting: Delivery Operations

## The business scenario

RedTag Consulting has grown since the Client Engagement Console shipped. Two things changed about how the firm works, and both of them break the assumptions the console was built on:

1. **Delivery work is now tracked as its own thing.** A client (**Account**) signs up for one or more pieces of work — an **Engagement**. Engagements are commercially sensitive: rates, margin, escalation notes. Nobody should see an engagement they aren't staffed on. That's a new custom object with **Private** org-wide defaults, and access has to follow the staffing decisions rather than the org chart.
2. **There are now two Salesforce orgs.** This org is the **Sales org** — where account managers work. A second org, the **Delivery org**, is where the delivery/ops team schedules consultants. The two have to talk to each other over a real, authenticated, credential-free-in-code connection.

The delivery team wants **Delivery Operations** built on top of the existing console, made of three pieces:

1. **Background jobs that keep engagement data honest** — nightly recalculation and periodic housekeeping, running unattended, over volumes too large for a single transaction (Part 1).
2. **A trusted org-to-org connection** — the Sales org pushes engagement data to the Delivery org and reads staffing status back, with no username, password, secret, or session id anywhere in Apex (Part 2).
3. **Record-level access that follows staffing** — when a consultant is staffed onto an engagement they can see it; when they roll off, they can't. Driven automatically by the staffing record, not by an admin clicking "Share" (Part 3).

Everything below is a **requirement, not a spec**. The data model sketched above is the minimum; naming, field lists, class structure, and design of your new work are up to you.

> **You need a second org for Part 2.** A free Developer Edition org is fine — sign up at [developer.salesforce.com/signup](https://developer.salesforce.com/signup). Set it up early; Connected App / OAuth settings can take a few minutes to propagate, and you don't want to discover that the evening before this is due.

---

## Part 0 — Study what you already have

Everything you need as a starting point is in your Homework 2 branch. Read these before writing anything new:

| Concept | Where | What it shows |
|---|---|---|
| Batchable, start/execute/finish | `classes/apexAsync/ApexAsyncOuterBatch.cls` + `ApexAsyncInnerBatch.cls` | The three-method contract and why chaining a second batch belongs in `finish()`. Note: **both of these are debug-only, no DML** — Part 1 is where you write one that actually changes data. |
| Schedulable kicking off a batch | `classes/apexAsync/ApexAsyncAccountScheduler.cls` | `Schedulable.execute()` → `Database.executeBatch()`, scheduled ad hoc from anonymous Apex with a cron expression. |
| Depth-guarded self-chaining | `classes/apexAsync/ApexAsyncChainedQueueable.cls` | `System.AsyncInfo` stack-depth tracking instead of a hand-rolled counter — the same "never chain unboundedly" instinct applies to jobs that re-schedule themselves. |
| Async testing quirks | `classes/apexAsync/ApexAsyncBatchTest.cls`, `ApexAsyncChainedQueueableTest.cls` | Why `Test.startTest()`/`stopTest()` makes async work run synchronously, and why the static `executionLog` trick only works inside a test transaction. |
| Callout shaped for a Named Credential | `classes/integration/IntegrationAccountCalloutService.cls` | `ENDPOINT = 'callout:Integration_Demo_API/accounts'` — the Named Credential it names **does not exist yet**. Part 2 is where you actually create one and make that call real. |
| Inbound REST + mocking | `classes/integration/IntegrationAccountRestResource.cls`, `IntegrationAccountCalloutMock.cls` | The receiving side of an integration, and how to test a callout without a network. |

Re-run the existing demos once so you've seen the async pieces work before you extend them:

```
npm run demo:batch-in-batch
npm run demo:scheduler
npm run demo:chained-queueables
```

Follow the conventions already in the repo: one folder per module under `classes/`, a matching `*Test.cls` for every class, an `.apex` script under `scripts/apex/` plus an `npm run demo:*` entry for anything you'd otherwise ask someone to paste into anonymous Apex, and **`Assert.*` in test code — never `System.assert*`**.

---

## User stories

These are the end-user view of the requirements. Acceptance criteria describe *observable behavior* — they don't dictate how you build it.

### Part 1 — Background jobs

**US-1.1 — Engagement health, recalculated nightly**
> As a delivery lead, I want engagement health recalculated automatically every night across every engagement in the org, so that the numbers I look at in the morning reflect yesterday's activity without anyone pressing a button.

- The recalculation runs over **all** engagements, not a capped subset, and completes even when the org holds far more records than one transaction could process.
- It runs on a schedule with no manual trigger.
- Running it twice in a row produces the same result — it's safe to re-run.

**US-1.2 — One bad record doesn't lose the night's work**
> As a delivery lead, I want a single broken engagement record to not abort the whole nightly run, so that one bad row doesn't cost me a day of stale data.

- If some records fail to update, the remaining records are still processed and saved.
- After the run, I can tell how many records succeeded and how many failed, and which ones failed.

**US-1.3 — Know the job ran**
> As a delivery lead, I want a summary at the end of each run, so that I find out about a silent failure from the summary rather than from a client.

- Every completed run leaves behind a record of what happened — how many processed, how many failed, when it started and finished.

**US-1.4 — Housekeeping on a different cadence**
> As a delivery lead, I want closed engagements archived on a weekly cadence, separate from the nightly health recalculation, so that housekeeping never delays the numbers I depend on daily.

- Two independent scheduled jobs exist on different cadences.
- I can see both of them scheduled in the org, and I can identify which is which.

### Part 2 — Org-to-org connection

**US-2.1 — Push an engagement to Delivery**
> As an account manager, when an engagement is ready for staffing, I want it sent to the Delivery org, so that the delivery team can staff it without me re-typing anything.

- Sending an engagement creates or updates the corresponding record in the Delivery org.
- The Sales org record shows whether the last send succeeded or failed, and when.

**US-2.2 — Read staffing status back**
> As an account manager, I want to see the Delivery org's current staffing status for my engagement, so that I can answer "when does my team start?" without asking anyone.

- I can retrieve the current status from the Delivery org for a given engagement.
- If the Delivery org is unreachable or returns an error, I see a clear failure rather than a blank or a stack trace.

**US-2.3 — No secrets in code**
> As the person who inherits this org, I want credentials to live in configuration and rotate without a deployment, so that rotating a secret isn't a code change.

- No username, password, client secret, token, or session id appears anywhere in Apex, LWC, tests, scripts, or version control.
- Access to the connection is granted by permission, not by code — a user without that permission cannot make the callout.

### Part 3 — Access that follows staffing

**US-3.1 — Staffed means visible**
> As a consultant, I want to see the engagements I'm staffed on, so that I can do my work without asking an admin for access.

- A consultant staffed onto an engagement can open that engagement record.
- A consultant not staffed on it cannot see it at all — not in list views, not in search, not by direct URL.

**US-3.2 — Rolled off means invisible again**
> As a delivery lead, I want access to disappear when someone rolls off an engagement, so that former team members can't read commercially sensitive notes after they've left the project.

- Removing a consultant's staffing revokes their access to that engagement.
- Revoking one consultant's access doesn't affect anyone else staffed on the same engagement.

**US-3.3 — Read-only vs. editable**
> As a delivery lead, I want the engagement lead to be able to edit an engagement while other team members can only read it, so that the record has one owner of the truth.

- Two levels of access are distinguishable on the same engagement, driven by the staffing record.

**US-3.4 — Access survives a reassignment**
> As a delivery lead, I want team access to survive a change of record owner, so that reassigning an engagement doesn't quietly wipe out the team's access.

- Changing the owner of an engagement leaves the staffed team's access intact.

---

## Part 1 — Batch + Scheduled Apex, for real this time

The batches in the repo are read-only demos. This part is about a batch you'd actually be willing to run against production data.

**Task 1.1 — Build a batch that changes data.**
Write a `Database.Batchable` job that recalculates something derived on every Engagement — a health/status field, a rollup the platform can't do declaratively, a days-since-last-activity, your choice — and **writes the result back with DML**. Decide and justify:

- your `start()` return type (`Database.QueryLocator` vs. `Iterable`) and what that choice costs you;
- your **scope size**, and what specifically in your `execute()` drove that number;
- whether you need `Database.Stateful`, and what you're keeping across chunks.

**Task 1.2 — Make it survive bad data.**
A partial failure must not roll back the chunk or abort the job. Handle per-record failure so that good records save and failures are captured — and make the job **idempotent**: running it twice must not double-count anything.

**Task 1.3 — Report on the run.**
`finish()` must leave behind a durable summary of the run: processed count, failure count, failed record ids, start/finish timestamps. Where that summary lives (a custom object, a platform event, an email, a Big Object) is your design decision — argue for it in your PR description.

**Task 1.4 — Schedule both jobs.**
Schedule the health recalculation nightly, and a second, independent housekeeping batch weekly. Provide a repeatable way to schedule and unschedule them — a script under `scripts/apex/` plus an `npm run demo:*` entry, not a paragraph of instructions telling someone what to paste in.

**Task 1.5 — Test it properly.**
Cover the happy path, the partial-failure path, and the scheduler. Your tests must prove:

- the batch processes records that span **more than one chunk** (not just a single `execute()` call);
- a failing record doesn't prevent the good ones from being saved;
- the scheduler actually schedules — assert against `CronTrigger`, don't just call `execute()` and hope.

Use `Assert.*` throughout.

Research and note in your PR description: which governor limits reset per `execute()` chunk and which are enforced across the whole job; what `Database.Stateful` actually costs; and what happens to a scheduled job when you try to deploy a change to the class it points at.

---

## Part 2 — Connected App + Named Credentials (Sales org ↔ Delivery org)

Two real orgs, one authenticated connection, zero credentials in code.

**Task 2.1 — Set up the Delivery org as the provider.**
In your second org: create a **Connected App** configured for server-to-server OAuth, and an **integration user** whose permissions are scoped to exactly what the integration needs and nothing more. Expose the data the Sales org needs — either the standard REST API or your own Apex REST resource (you have one in the repo to model). Decide what "an engagement" looks like on that side; it does not have to be the same object.

**Task 2.2 — Set up the Sales org as the consumer.**
In this org: create an **External Credential** (authentication protocol + principal) and a **Named Credential** pointing at the Delivery org, and grant access to the external credential principal via a **permission set**. The permission set is part of the deliverable — access is a permission, not a code path.

**Task 2.3 — Make the callout real.**
Write the Apex that sends an engagement to the Delivery org and reads staffing status back, calling through `callout:Your_Named_Credential/...`. Rules:

- no secrets, tokens, or endpoints hardcoded anywhere;
- non-2xx responses, timeouts, and malformed bodies are handled and surfaced as a clear failure, not an unhandled exception;
- the Sales org record records the outcome and timestamp of the last send.

**Task 2.4 — Prove it end to end, then test it without a network.**
Demonstrate a real round trip between the two orgs (screenshot, debug log, or the created record in the Delivery org — say which in your PR). Then write tests using `HttpCalloutMock` covering success, a 4xx, a 5xx, and a malformed response body. Tests must not depend on the second org being reachable.

Research and note in your PR description:

- which OAuth flow you chose (client credentials, JWT bearer, an Auth. Provider + named principal, per-user) and why it fits a server-to-server org-to-org link;
- **named principal vs. per-user** — what each means for who the Delivery org thinks is calling, and when you'd want each;
- what happens when the access token expires mid-integration, and who refreshes it;
- why this is better than a Custom Setting holding a username and password — be specific, "it's more secure" is not an answer.

---

## Part 3 — `__Share` records + record automations

This is the part where sharing stops being a checkbox and becomes code.

**Task 3.1 — Build the model with Private OWD.**
Create `Engagement__c` (or your name for it) with **org-wide default = Private**, plus a way to represent staffing — a consultant assigned to an engagement in some role, with something that distinguishes an editor from a reader. Everything below hangs off that staffing record.

**Task 3.2 — Grant access with Apex managed sharing.**
Write the service that creates and deletes `Engagement__Share` rows so that a consultant's access matches their staffing. Requirements:

- define and use a **custom Apex sharing reason** — do not reuse `Manual`;
- map the staffing role to the right `AccessLevel`;
- **bulk-safe**: no DML or SOQL inside a loop, and correct behavior when many staffing records change in one transaction;
- handle partial failure on the share DML rather than letting one bad row abort the transaction;
- be deliberate about `with sharing` / `without sharing` / `inherited sharing` on this class, and be ready to explain the choice.

**Task 3.3 — Automate it.**
Wire the share service to fire automatically from the staffing record — on create, on update (role changed, consultant changed), and on delete/deactivate. Choose your automation (record-triggered Flow, Apex trigger, or a combination) and **justify the choice in your PR description**. Whatever you pick, an admin must never have to touch a Share record by hand.

**Task 3.4 — Prove the access rules with tests.**
Create at least two test users. Using `System.runAs`, assert that:

- a staffed consultant can query and open the engagement;
- an unstaffed consultant gets **nothing** — assert on an empty result, not on a caught exception;
- an editor can update the record and a reader cannot;
- removing staffing removes access;
- removing one consultant's staffing does not affect another consultant on the same engagement;
- changing the engagement's **owner** leaves the team's Apex-managed shares intact.

Use `Assert.*` throughout. Watch out for `@isTest(SeeAllData=false)` interactions with user setup and mixed-DML — expect to hit `System.runAs` for the user insert.

Research and note in your PR description:

- the order of precedence of OWD, role hierarchy, sharing rules, manual sharing, and Apex managed sharing — which one wins when two disagree;
- why an Apex sharing reason survives an owner change when a manual share doesn't;
- what "sharing recalculation" is, when the platform runs it, and what that means for a share row you created in Apex;
- what changes about all of this on a standard object like Account (hint: there's no such thing as a custom sharing reason there) — and what you'd do instead.

---

## Deliverables checklist

- [ ] A batch that performs real DML, with a justified scope size and `Database.Stateful` decision (Task 1.1)
- [ ] Per-record failure handling that keeps good records and is safe to re-run (Task 1.2)
- [ ] A durable run summary written in `finish()` (Task 1.3)
- [ ] Two independent scheduled jobs on different cadences, plus scripts to schedule/unschedule them (Task 1.4)
- [ ] Tests covering multi-chunk processing, partial failure, and `CronTrigger` (Task 1.5)
- [ ] A Connected App + scoped integration user in the second org, and something for the Sales org to call (Task 2.1)
- [ ] External Credential + Named Credential + permission set in this org (Task 2.2)
- [ ] Apex calling through `callout:` with real error handling and no secrets anywhere (Task 2.3)
- [ ] Evidence of a real cross-org round trip, plus `HttpCalloutMock` tests for success/4xx/5xx/malformed (Task 2.4)
- [ ] `Engagement__c` with Private OWD and a staffing record (Task 3.1)
- [ ] Bulk-safe Apex managed sharing using a **custom sharing reason** (Task 3.2)
- [ ] Automation that keeps shares in sync on insert/update/delete, with the choice justified (Task 3.3)
- [ ] `System.runAs` tests proving grant, revoke, read vs. edit, isolation between consultants, and survival of an owner change (Task 3.4)
- [ ] All tests use `Assert.*`, never `System.assert*`
- [ ] A short write-up (a few sentences per part) of what you learned and what surprised you — same spirit as the platform quirks called out in `ApexAsyncChainedQueueableTest.cls`

## What "done" looks like as one system

An account manager marks an engagement ready for staffing; it lands in the Delivery org over an authenticated connection that contains no credentials in code (Part 2). The delivery team staffs consultants onto it, and each of those consultants — and nobody else — can suddenly see the engagement, with the lead able to edit it and the rest read-only; roll someone off and their access is gone (Part 3). Overnight, a scheduled batch recalculates health across every engagement in the org, survives bad rows, and leaves a summary behind; a separate weekly job archives what's closed (Part 1). No piece here exists to demonstrate a concept in isolation — take any one of them out and Delivery Operations stops working.
