# Homework 2 — RedTag Consulting: Client Engagement Console

## The business scenario

RedTag Consulting is a boutique consulting firm. Every client company is an **Account**; every stakeholder at that client (sponsor, budget holder, day-to-day contact) is a **Contact** on that Account. No custom objects — everything below runs on the standard Account/Contact model already in this org.

The delivery team wants a single internal system, the **Client Engagement Console**, made of the pieces you've already seen built in this repo plus new pieces you're going to design and build yourself:

1. An interactive **Home/App page** where account managers browse and filter clients (already built — this is your reference implementation).
2. A **new-client onboarding action** on Account that walks a rep through a guided flow *and* shows a live preview alongside it (new — Part 3).
3. A **printable client summary** an account manager can hand someone in a meeting (new — Part 2).
4. **Nightly housekeeping jobs** that keep the console's data fresh and demonstrate safe patterns for self-chaining background work (already built — study, then extend).

This homework does **not** touch the integration module (DTOs / outbound callout / inbound REST) — that's a separate assignment.

Everything below is a requirement, not a spec. You have the reference source already in this repo (Part 0) to learn the *patterns* from — naming, structure, and design of your new work is up to you.

---

## Part 0 — Study the reference implementation

Before writing anything new, read through what's already in `force-app/main/default/`:

| Concept | Where | What it shows |
|---|---|---|
| Parent owns data + filter, child is pure display | `lwc/lwcParentAccountList`, `lwc/lwcChildAccountCard` | `@api get/set` on the child re-renders every time the parent hands down a new filtered array — the getter/setter collection-refresh pattern. |
| All three decorators | `lwc/lwcDecoratorsShowcase` | `@wire` (property form + function form) and `@track` (why mutating a nested field needs it), each with a `console.log`. |
| Decoupled pub/sub | `lwc/lwcAccountEditorPanel` + `lwc/lwcAccountDatatablePanel` + `messageChannels/AccountUpdateChannel` | Lightning Message Service — editing an Account in one component refreshes a datatable in a completely unrelated component. |
| Aura hosting an LWC | `aura/auraLwcInteropDemo` + `lwc/lwcAuraChild` | Aura can embed an LWC child directly; LWC can never host Aura. Part 3 asks you to extend this same idea. |
| Apex basics | `classes/apexBasics/` | Collections, SOQL (relationship subqueries, aggregates, semi-joins), custom exceptions. Debug-log only, no DML. |
| Self-chaining queueable with a real depth guard | `classes/apexAsync/ApexAsyncChainedQueueable.cls` | Uses `System.AsyncInfo.getCurrentQueueableStackDepth()` / `hasMaxStackDepth()` / `getMaximumQueueableStackDepth()` instead of a hand-rolled counter, so it can never chain unboundedly. |
| Batch-in-a-batch | `classes/apexAsync/ApexAsyncOuterBatch.cls` + `ApexAsyncInnerBatch.cls` | Why the nested `Database.executeBatch()` call belongs in `finish()`, not `execute()`. |
| Scheduler kicking off a batch chain | `classes/apexAsync/ApexAsyncAccountScheduler.cls` | `Schedulable.execute()` starting the batch-in-batch chain above. |

Run the existing demo scripts once each so you've seen them work before you build anything new:

```
npm run demo:apex-basics
npm run demo:chained-queueables
npm run demo:batch-in-batch
npm run demo:scheduler
```

---

## User stories

These give you the detailed, end-user view of each requirement above. Acceptance criteria describe *observable behavior* — they don't dictate how you build it.

### Part 1 — LWC console

**US-1.1 — Browse a client's contacts, filtered**
> As an account manager, I want to see the contacts for a client account, filtered by name, so that I can quickly find the right stakeholder without scrolling through a long list.

- Given an Account with multiple Contacts, when I open its contacts view, I see all of them.
- When I type into the filter, the visible list narrows to matching contacts as I type.
- Clearing the filter shows the full list again.

**US-1.2 — Narrow the client list by industry**
> As an account manager, I want to filter the client list by industry as well as by name, so that I can narrow down to a specific market segment.

- I can apply a name filter, an industry filter, or both at once.
- Combining both filters shows only Accounts matching *both* conditions, not either.

**US-1.3 — Stay in sync across the console**
> As an account manager, I want every view of an Account to reflect the latest edit, no matter where in the console that edit happened, so that I'm never looking at stale information.

- When I edit an Account's name from one part of the console, any other open view showing that Account (including your new contacts view) updates without a manual refresh.

### Part 2 — Printable client summary

**US-2.1 — Generate a one-page summary**
> As an account manager, I want to generate a one-page printable summary of a client account, so that I can bring it to a client meeting without a laptop.

- From an Account record, I can trigger the summary in one click.
- The summary shows the account's key details and its contacts.
- The summary is genuinely printable (a real document, not a scrollable web page).

**US-2.2 — A summary that never looks broken**
> As an account manager, I want the summary to look correct even for a brand-new client with no contacts yet, so that I don't hand someone a broken document.

- Generating a summary for an Account with zero Contacts shows a sensible message instead of an empty/broken table.

### Part 3 — Guided onboarding

**US-3.1 — Guided, multi-step onboarding**
> As a sales rep, I want to be guided step-by-step through onboarding a new client, so that I don't forget to capture key details.

- Starting onboarding presents a series of screens, not a single long form.
- Completing all screens saves the captured details to the Account.

**US-3.2 — See what you're about to save**
> As a sales rep, I want to see a live preview of what I'm about to save while I'm filling out the onboarding steps, so that I can catch mistakes before submitting.

- As I fill in each onboarding screen, a visible preview updates to reflect my answers so far, before I've finished the flow.

**US-3.3 — One click into onboarding**
> As a sales rep, I want onboarding to start automatically from the standard place I'd expect, so that I don't have to remember to go find a special page.

- Triggering the standard Account action (the one you've overridden) launches your onboarding experience instead of the standard page.
- Finishing (or cancelling) returns me to the Account record.

### Part 4 — Housekeeping & reporting

**US-4.1 — Trustworthy numbers every morning**
> As a delivery lead, I want a nightly job to keep client data fresh without manual intervention, so that the console's numbers are always trustworthy each morning.

- The existing batch-in-batch chain runs on a nightly schedule without anyone manually kicking it off.

**US-4.2 — Weekly onboarding volume**
> As a delivery lead, I want to see how many new clients were onboarded this week, so that I can report progress without pulling a manual report.

- Running the reporting example produces a count of Accounts onboarded through the new flow within the current week.

---

## Part 1 — Extend the LWC console (reinforcement)

**Task 1.1 — A second parent/child pair, same pattern, different object.**
Account managers also need to browse the **Contacts under a given Account**, filterable, the same way they browse Accounts today. Build a parent/child LWC pair that reproduces the same shape as the reference implementation — parent owns the data and a filter, child is a pure display component driven entirely by an `@api` getter/setter. Decide your own component names, filter criteria, and layout.

**Task 1.2 — Add a second filter to the reference component.**
Account managers want to narrow the existing client list by industry, not just by name. Extend the reference Account list so both conditions can apply together.

**Task 1.3 — Wire your new pair into the pub/sub channel.**
Editing an Account anywhere in the console should keep every relevant view in sync — including the Contacts view you just built in 1.1. Prove the existing bus-event channel generalizes beyond the two components that already use it.

---

## Part 2 — New: printable client summary

Account managers need something they can print or attach to an email before a client meeting — a document, not a Lightning page, and it needs to render correctly regardless of who opens it or on what device.

**Task 2.1 — Build a printable, one-page client summary.**
Design and build a document generation solution for a given Account that includes, at minimum, the client's key details and a list of their contacts. Pick the Salesforce technology suited to generating a real, printable document from a record (this is not a Lightning/LWC screen).

**Task 2.2 — Give it an entry point.**
An account manager should be able to get from an Account record to this summary in one click. Wire up an entry point that's scoped to *viewing/generating* the summary — don't reuse the standard record actions you're overriding in Part 3.

**Task 2.3 — Handle the empty-state.**
The summary should render sensibly for an Account with zero related Contacts — no broken/blank sections.

Research and note in your PR description: what are the real rendering constraints of the technology you chose (JavaScript, CSS, layout/page-break behavior), and how did those constraints shape your design?

---

## Part 3 — New: onboarding action override (hosting a Screen Flow *and* a custom component together)

This is the pattern from `auraLwcInteropDemo` taken one step further: instead of hosting *just* a custom component, the same host also needs to run a guided, multi-step Screen Flow, with both visible together.

**Task 3.1 — Build the onboarding flow.**
Design a Screen Flow that collects a few onboarding fields for a new Account across multiple screens, and saves them to the Account.

**Task 3.2 — Build a live preview component.**
Build a small component that only displays a live "here's what you're about to save" summary as the flow progresses — it doesn't talk to Apex itself; it's purely fed whatever it's given.

**Task 3.3 — Host both together.**
Build the container that embeds your flow and your preview component side by side (or in sequence), keeps the preview updated as the flow progresses, and returns the user to the Account record when the flow finishes. Think about which technology *can* host both a Screen Flow and your component type — not every combination is possible in every direction (see the note on Aura vs. LWC in Part 0).

**Task 3.4 — Wire it up as an action override.**
Override one of the standard Account actions (Setup → Object Manager → Account → Buttons, Links, and Actions) to launch your Part 3.3 container instead of the standard page. Confirm the override actually fires from the UI.

---

## Part 4 — Tie the housekeeping jobs to the new work

**Task 4.1** — Add a new read-only SOQL example (debug-logged only, no DML, consistent with the rest of the basics playground) that reports how many Accounts were onboarded through your new flow this week.

**Task 4.2** — Schedule the existing batch-in-batch chain to run nightly, and in your PR description explain, in your own words, why the nested `Database.executeBatch()` call belongs where it does rather than in `execute()`.

---

## Deliverables checklist

- [ ] A parent/child LWC pair for Contacts-under-an-Account, using the getter/setter collection-refresh pattern (Task 1.1)
- [ ] A second (combinable) filter added to the reference Account list (Task 1.2)
- [ ] Your new Contacts component reacts to Account edits via the existing pub/sub channel (Task 1.3)
- [ ] A printable client summary, reachable in one click from the Account record, that handles the no-contacts case (Task 2.1–2.3)
- [ ] A multi-screen onboarding flow that saves to the Account (Task 3.1)
- [ ] A live preview component fed entirely by external input (Task 3.2)
- [ ] A container hosting both together, wired as a real action override on Account (Task 3.3–3.4)
- [ ] A new read-only SOQL example reporting weekly onboarding volume (Task 4.1)
- [ ] The batch-in-batch chain actually scheduled, plus a written explanation of the `finish()` placement (Task 4.2)
- [ ] A short write-up (a few sentences per part) of what you learned and anything that surprised you — same spirit as the platform quirks called out in `ApexAsyncChainedQueueableTest.cls`

## What "done" looks like as one system

An account manager opens the Home page and browses/filters clients (Part 0/1). They trigger the onboarding action on Account and get walked through it with a live preview instead of a bare form (Part 3). Before a client meeting, they generate a printable summary to bring along (Part 2). Overnight, a scheduled job keeps derived data fresh via the batch-in-batch chain, using the same safe self-chaining pattern demonstrated by the queueable elsewhere in the org (Part 4). That's the whole console — no piece exists just to demonstrate a concept in isolation; every piece is something the console actually needs.




## Write-up

I've dived deeper and understood a lot about the relationship between the parent and child components, but I'd like to learn more about some of the specifics of passing data between different components (for example, updating a Contact and updating the table on the Account page).

I also learned new layout tags, such as apex:block and apex:repeat, which I used when creating the account summary. I also learned how to override a standard Aura Component action in combination with a flow. However, the component behavior is still unclear to me (why am I setting the flow to open as a modal window, but it still opens on a new page).

The SOQL query for the employees hired this week turned out to be the easiest task; it was nice to complete it after the difficulties with the Aura Component. Scheduling the batch job was also quite simple, and I did it declaratively through setup.