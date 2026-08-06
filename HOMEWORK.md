# Homework 4 — RedTag Consulting: The Support Desk

## The business scenario

RedTag Consulting delivers engagements. Engagements produce clients, and clients produce problems — so the firm is standing up a **Support Desk**.

Until now every client issue arrived as an email to whichever consultant the client happened to have a phone number for. That doesn't scale and it doesn't survive an audit. From now on:

- Every client issue is a **Case**, raised against the **Account** and, where relevant, linked to the **Engagement** it belongs to.
- What RedTag has promised that client — how fast someone responds, how fast it gets fixed — is **contractual**, and different clients bought different tiers. The platform has to enforce those promises, measure them, and make a breach visible while there's still time to do something about it.
- Clients raise and track their own cases in a **self-service portal**, and can start a **live chat** from it when the portal isn't enough.
- When something is about to breach or has breached, the on-call team finds out **in Slack**, where they already live — not by refreshing a Salesforce list view.
- The **Delivery org** (already connected — you built that link in Homework 3) needs to know when a client is escalating, because that changes staffing decisions.

Three pieces to build:

1. **The service layer** — entitlements, SLA milestones, a portal, and chat (Part 1).
2. **The engine** — background jobs that evaluate SLA risk across the whole case load and push escalations to the Delivery org over the existing Named Credential, without tripping over governor limits (Part 2).
3. **The notification path** — the standard Slack integration, so escalations land in a channel (Part 3).

Everything below is a **requirement, not a spec**. Object names, field lists, class structure, flow design and layout are yours to decide.

---

## Part 0 — Where you're starting from

You are building on top of your own Homework 3 solution. Read your own code again before you extend it — several tasks below exist specifically because of what's in it:

| What you already have | Where | Why it matters here |
|---|---|---|
| `Engagement__c`, `Engagement_Member__c`, `Batch_Log__c` | your org | Cases hang off Accounts and Engagements. Reuse `Batch_Log__c` for the new jobs rather than inventing a second logging object. |
| Working org-to-org connection | Named Credential `Delivery_Org_API` | Part 2 sends escalations over this. You don't have to rebuild the auth — you have to use it correctly under load. |
| `DeliveryCalloutService`, `DeliveryIntegrationService` | `classes/` | `sendEngagementToDelivery()` performs **one callout per record inside a `for` loop**. Read it again and work out what happens when it's handed 150 ids. Part 2 makes you fix exactly this. |
| `DeliveryIntegrationService.getStaffingStatusFromDelivery()` | `classes/` | An `@InvocableMethod` that takes a `List<Id>` and then processes only `engagementIds[0]`. Flow bulkifies invocable calls. Work out what that means for the other 199 records. |
| `SendEngagementQueueable` | `classes/` | `Queueable` + `Database.AllowsCallouts`, but no chaining and no retry. Part 2 asks for both. |
| `EngagementHealthBatch` | `classes/` | `Database.Batchable` + `Schedulable` + `Database.Stateful` in one class, with `Database.update(scope, false)` and a `Batch_Log__c` summary in `finish()`. That's the shape to build on. |
| `EngagementMemberSharingService` | `classes/` | `Engagement__Share` with the `Partner_Access__c` row cause. Part 1 raises the same question for Cases seen through a portal — with a different answer. |
| `DeliveryCalloutMock` | `classes/` | Extend it. Part 2's tests need it to return different responses on successive calls, which it can't do today. |

**A standing requirement for this homework:** everything you build must be **retrieved into source and committed**. Your Homework 3 branch has classes referencing `Engagement__c`, `Batch_Log__c` and a `Partner_Access__c` sharing reason that exist only in your org — there is no `objects/` folder in the branch, so nobody can deploy or review your work from it. This time the branch must contain the object and field metadata, the entitlement process, the flows, the Experience Cloud site, the messaging deployment, and the permission sets. If a reviewer can't deploy it to a fresh org, it isn't done.

Conventions carry over: one `*Test.cls` per class, anything runnable gets a `scripts/apex/*.apex` file plus an `npm run demo:*` entry, and **`Assert.*` in tests — never `System.assert*`**.

---

## User stories

### Part 1 — Service layer

**US-1.1 — Promises the platform enforces**
> As a support lead, I want each client's contractual response and resolution times enforced by the system, so that "we said four hours" is something the platform tracks rather than something a consultant remembers.

- A case raised against a client with a support contract automatically picks up that client's entitlement — nobody chooses it from a picklist.
- The case shows the target time for first response and for resolution, and shows whether each was met.
- A case raised against a client with **no** contract is still workable, and is visibly distinguishable from an entitled one.

**US-1.2 — Different clients bought different things**
> As a support lead, I want premium clients to get faster targets than standard clients, so that the tiers we sell mean something operationally.

- At least two tiers exist with genuinely different target times.
- Moving a client from one tier to another changes the targets on their **new** cases.

**US-1.3 — Warned before the breach, not after**
> As a support agent, I want to be warned while a target is still reachable, so that I can act instead of writing an apology.

- An approaching target produces a visible signal before the deadline passes.
- A missed target is recorded as missed and stays visible afterwards — it isn't silently cleared when the case is finally closed.

**US-1.4 — Clients help themselves**
> As a client contact, I want to raise a case and check on my existing ones myself, so that I don't have to email someone and wait.

- From a public-facing site I can log in, raise a case, and see the status of my own cases.
- I can see **only** my own account's cases — never another client's.

**US-1.5 — Chat when the portal isn't enough**
> As a client contact, I want to start a chat from the portal when self-service isn't answering my question, so that I can reach a person without leaving the page.

- A chat entry point is visible on the portal.
- Starting a chat routes the conversation to a support agent inside Salesforce, and the agent can see who they're talking to.
- The conversation is retained against a record afterwards — it isn't lost when the window closes.

### Part 2 — The engine

**US-2.1 — The whole case load, evaluated**
> As a support lead, I want SLA risk evaluated across every open case in the org on a schedule, so that nothing rots quietly in a queue nobody watches.

- The evaluation covers all open cases, not a capped subset, and completes at volumes larger than one transaction can hold.
- Each run leaves a summary behind: how many were evaluated, how many are at risk, how many breached, how many failed to process.

**US-2.2 — Escalation follows rules, not moods**
> As a support lead, I want escalation to follow written rules consistently, so that whether a case gets escalated doesn't depend on who happened to be looking at it.

- Escalation is decided by defined, documented criteria combining at minimum: the client's tier, how close the case is to its target, and how long it has been untouched.
- Re-running the evaluation does not re-escalate a case that is already escalated, and does not send a duplicate notification.

**US-2.3 — Escalations reach Delivery**
> As a delivery lead, I want the Delivery org to be told when one of my clients escalates, so that I can react before it becomes a staffing emergency.

- Every escalated case is transmitted to the Delivery org.
- A run that escalates **several hundred** cases still delivers all of them.
- A transient failure at the far end is retried, and something that fails repeatedly is recorded as failed rather than retried forever or silently dropped.
- I can look at a case and tell whether its escalation was delivered, when, and if not, why.

### Part 3 — Slack

**US-3.1 — The on-call team hears about it in Slack**
> As an on-call engineer, I want escalations posted to my team's Slack channel, so that I find out without watching a Salesforce tab.

- An escalation posts a message to a Slack channel automatically.
- The message contains enough to triage without opening Salesforce: which client, which case, what tier, what's about to breach or has breached.
- The message links back to the case record.

**US-3.2 — No duplicate pings**
> As an on-call engineer, I want one message per escalation, so that I don't learn to ignore the channel.

- A case that is escalated once produces one message, even if the evaluation job runs again before anyone touches the case.

---

## Part 1 — Service Cloud: entitlements, portal, and chat

**Task 1.1 — Turn the support model on.**
Enable Entitlement Management and build the model: **Entitlements** tied to your client Accounts, and whatever you need above them (Service Contracts, Entitlement Templates) to represent "this client bought this level of support". Decide how much of that hierarchy you actually need and defend the choice — don't build a Service Contract layer just because it exists.

**Task 1.2 — Build the SLA clock.**
Create an **Entitlement Process** with at least two **Milestones** — a first-response target and a resolution target — and at least **two tiers** with different targets. Requirements:

- milestones must **complete** when the real-world event happens (an agent replies; the case is resolved), not when someone remembers to tick a box;
- **Business Hours** must be applied, and you must be able to explain what changes when they are — a four-hour target starting at 17:00 on a Friday should not be breached over the weekend;
- an approaching target and a violated target must both be visible on the case, and a violation must remain visible after closure.

Make the entitlement attach itself: a case raised for a client with a contract picks up the right entitlement automatically. Choose your mechanism (Entitlement-based assignment via automation, a record-triggered flow, Apex) and say why.

**Task 1.3 — Build the client portal.**
Stand up an **Experience Cloud site** where an authenticated client contact can raise a case and see their own cases. Then answer the access question properly:

- what licence type are your portal users, and what does that licence *not* let them do?
- how does a portal user see their own account's cases and **nothing else** — which mechanism actually delivers that, and is it the same mechanism you used for `Engagement__Share` in Homework 3? (It is not. Explain the difference.)
- prove the isolation: log in as a contact from Client A and demonstrate that Client B's cases are unreachable, including by direct record URL.

**Task 1.4 — Put chat on the portal.**
Add a chat entry point to the site, routed to a Salesforce agent, with the conversation persisted against a record afterwards.

> **Read this before you start:** legacy **Chat (Live Agent)** and the old Embedded Service Chat deployment have been retired. The current technology for web chat is **Messaging for In-App and Web (MIAW)** — an Embedded Service deployment of type *Messaging for Web*, backed by a Messaging Channel, with routing configured through Omni-Channel. Build it with MIAW. Check what your org actually offers before you begin, and if what you see doesn't match this note, **write down what you found** — that discrepancy is worth more to you than following an instruction blindly.

You will need to configure routing (Omni-Channel: a routing configuration, a queue or flow-based routing, a service channel, and an agent with capacity) before a chat can reach anyone. A chat button that routes to nobody is not a finished task. Demonstrate a real conversation end to end: client-side widget → agent console → transcript on the record. Screenshots in the PR.

Research and note in your PR description:

- what a milestone's "target date" is measured from, and what recalculates it;
- what happens to a running milestone when a case is closed and then reopened;
- the difference between a Milestone Action's time triggers and a scheduled job — when would you use each? (You're about to build the scheduled job in Part 2. Argue for why it's needed **in addition to** milestone actions, or argue that it isn't.)

---

## Part 2 — Queueable + Batch, under real load

This is the part where the async patterns stop being demos. Read your `DeliveryIntegrationService` again first.

**Task 2.1 — Build the SLA evaluation batch.**
A scheduled `Database.Batchable` that walks every open case and classifies it — on track, at risk, breached — using the entitlement/milestone data from Part 1. Requirements:

- the classification logic lives in a **separate, unit-testable class**, not inline in `execute()`. You must be able to test the rules without running a batch;
- the escalation decision combines at least three inputs (tier, proximity to target, age/time since last activity) and is written down somewhere a human can read;
- **business-hours-aware** — reuse the same `BusinessHours` your entitlement process uses, don't reimplement elapsed time with `Datetime.now().getTime()` arithmetic;
- `Database.Stateful` for the counters, per-record failure handling via `Database.update(scope, false)`, and a `Batch_Log__c` summary in `finish()` — the shape you already have in `EngagementHealthBatch`;
- **idempotent**: a second run must not re-escalate, re-notify, or double-count anything.

**Task 2.2 — Send the escalations without blowing the callout limit.**
Escalated cases must reach the Delivery org over the existing `Delivery_Org_API` Named Credential. The naive version of this — a callout per record in a loop — is already in your codebase and will fail. Requirements:

- work out and state the **actual limit** you're up against (callouts per transaction, and the total callout time per transaction), then design around it;
- a run that escalates **500 cases** must deliver all 500. That means chunking the work across transactions — a **chained Queueable** that processes a batch of ids, then enqueues itself for the next chunk;
- the chain needs a **depth/termination guard**. You saw the platform's own mechanism in `ApexAsyncChainedQueueable` (`System.AsyncInfo`); decide whether it applies here and what your stopping condition actually is;
- **batch off, then hand off**: decide whether the callouts happen inside the batch (`Database.AllowsCallouts`) or whether `finish()` hands off to the queueable chain — and justify it. There is a defensible answer either way; an unjustified one is wrong.

**Task 2.3 — Make failure survivable.**
- Retry a transient failure (timeout, 5xx) with a **bounded** number of attempts and increasing delay between them — say how you achieve a delay, given that Apex has no `sleep()`;
- do **not** retry something that will never succeed (a 400, a 404, a malformed payload) — distinguish the two;
- after the final attempt, record the failure durably against the case: status, timestamp, last error. The `Last_Sync_Status__c` / `Last_Sync_Date__c` / `Last_Sync_Error__c` pattern you used on `Engagement__c` is a reasonable model;
- a failure delivering one case must not stop the other 499.

**Task 2.4 — Fix the bulkification bug you already shipped.**
`getStaffingStatusFromDelivery()` accepts a `List<Id>` and processes `engagementIds[0]`. Fix it: handle the full list, return one result per input in the same order (that ordering contract is what Flow relies on), and cover it with a test that passes in more than one id and asserts on every result. While you're there, note in your PR what the invocable-method contract actually requires and what breaks when it's violated.

**Task 2.5 — Test it like you mean it.**
- unit tests for the escalation rules with **no** batch and **no** callouts — pure logic, many cases, boundary values (exactly at the target, one minute before, one minute after, outside business hours);
- a batch test proving multi-chunk processing and partial failure;
- callout tests using a **stateful** mock: extend `DeliveryCalloutMock` so it can return a 500 on the first call and a 200 on the retry, and assert that the retry path actually works;
- a test proving idempotency: run the evaluation twice, assert nothing escalates or notifies twice;
- `Assert.*` throughout, and assert on **outcomes** (field values, records created, mock call counts) — not on debug logs.

Research and note in your PR description: why a `Queueable` can make callouts but a plain trigger can't; what `Database.AllowsCallouts` actually changes; what happens to a chained queueable when an uncaught exception is thrown mid-chain; and how you'd find out tomorrow morning that last night's chain died at chunk 3 of 12.

---

## Part 3 — Slack (the standard integration)

Use the **out-of-the-box** Salesforce↔Slack integration. Do not build a custom Slack app, do not write an Apex HTTP callout to `chat.postMessage`, do not use an incoming webhook. The point of this part is knowing what the platform gives you for free — you already proved you can hand-roll an integration in Homework 3.

**Task 3.1 — Connect the workspace.**
Set up the Salesforce for Slack connection: install/enable the standard Slack app for Service, connect your Slack workspace (a free workspace is fine — create one if needed), and link the users who need it. Note what permissions and setup steps were required.

**Task 3.2 — Post escalations to a channel.**
Build a **record-triggered Flow** on Case that uses the **standard Slack actions** to post to a channel when a case escalates. The message must carry: client name, case number and subject, tier, which target is at risk or breached, and a **working link back to the case record**.

**Task 3.3 — Post exactly once.**
Your Part 2 job runs on a schedule and may touch the same case repeatedly. The channel must get one message per escalation. Design for that — a flag on the case, an entry criteria that only fires on the transition into the escalated state, whatever you choose — and prove it: run the evaluation twice and show one message.

**Task 3.4 — Show it working.**
Screenshot the Slack message in the PR, and include the case it came from.

Research and note in your PR description:

- which Slack actions the standard integration exposes to Flow, and what it **can't** do that would push you toward a custom app;
- what happens to your Flow when the Slack workspace is disconnected or the target channel is archived or renamed — does the Case save still succeed?
- compare this to what you built in Homework 3: when is "install the standard app" the right call, and when is a Named Credential + custom callout the right call? Answer with criteria, not preferences.

---

## Deliverables checklist

- [ ] Entitlement Management enabled, with entitlements attaching to cases automatically (Task 1.1)
- [ ] An Entitlement Process with first-response and resolution milestones, at least two tiers, and Business Hours applied (Task 1.2)
- [ ] Approaching and violated targets both visible on the case; violations persist after closure (Task 1.2)
- [ ] An Experience Cloud site where a client contact raises and tracks their own cases (Task 1.3)
- [ ] Demonstrated proof that Client A cannot reach Client B's cases, including by direct URL (Task 1.3)
- [ ] A working chat entry point on the site, routed via Omni-Channel to an agent, with a persisted transcript (Task 1.4)
- [ ] A scheduled SLA evaluation batch with the rules in a separately testable class (Task 2.1)
- [ ] Business-hours-aware, idempotent evaluation with a `Batch_Log__c` run summary (Task 2.1)
- [ ] A chained Queueable that delivers 500 escalations to the Delivery org without breaching callout limits (Task 2.2)
- [ ] Bounded retry with backoff, non-retryable failures distinguished, outcome recorded on the case (Task 2.3)
- [ ] `getStaffingStatusFromDelivery()` bulkified, ordering contract respected, tested with multiple ids (Task 2.4)
- [ ] Rule unit tests with boundary values, multi-chunk batch test, stateful callout mock proving retry, idempotency test (Task 2.5)
- [ ] Standard Slack integration connected, with the setup steps written down (Task 3.1)
- [ ] Record-triggered Flow posting an actionable, linked escalation message to a channel (Task 3.2)
- [ ] Exactly-once posting, demonstrated across two evaluation runs (Task 3.3)
- [ ] Screenshots: chat end to end, portal isolation, the Slack message (Tasks 1.3, 1.4, 3.4)
- [ ] **All of it retrieved into source and committed** — objects, fields, entitlement process, site, messaging deployment, flows, permission sets. Deployable to a fresh org (Part 0)
- [ ] All tests use `Assert.*`, never `System.assert*`
- [ ] A short write-up (a few sentences per part) of what you learned and what surprised you

## What "done" looks like as one system

A client contact hits a problem, opens RedTag's portal, and raises a case — or starts a chat when the portal isn't answering, and reaches a real agent (Part 1). The case picks up that client's contractual targets automatically, and the clock runs against business hours, not wall-clock hours. Overnight — and every few hours — a scheduled job sweeps every open case in the org, applies the escalation rules consistently, and hands the escalated ones to a chained queueable that delivers all of them to the Delivery org without tripping a callout limit, retrying what deserves retrying and recording what doesn't (Part 2). The moment a case escalates, the on-call channel in Slack gets one message with everything needed to triage it and a link straight to the record (Part 3).

Take out the entitlements and there's nothing to measure. Take out the batch and nobody notices until the client calls. Take out Slack and the escalation sits in a list view nobody has open. That's the Support Desk.
