# Design · clients list v2 + timeline · 2026-12-02

Two branches, UI only, not merged.

| Part | Branch | Commit | Made from |
|---|---|---|---|
| 1. Clients list v2 | `design/clients-list-v2` | `9c551b2` | `design/clients-plans` (`f7fda0d`) |
| 2. Timeline | `design/timeline` | `05a8667` (+ mockup sync `e1cc176`) | integration `ff59810` |

**Checks**
- Both branches: the web build passes.
- Part 1: the full Playwright suite passed 69/69.
- Part 2: the full Playwright suite passed 71/71. The first run had 8 failures, all from timeline wording (see Tests), and the second full run passed.

Shots are named `p1-*` and `p2-*`, in `before/` and `after/`, at 1280 and 1024.

## Part 1. Clients list v2

The one-column layout of clients-plans is undone. The previous columns are back: Name & mobile, Ends on, Membership, PT, Balance due, Pending, Sales rep, Branch and Actions. Everything else from clients-plans stays: the Plans tab, the profile card and the dropdowns.

The table is narrower because text breaks into short lines:
- **Whole phrases:** the parts between " · " never break inside themselves. "Membership renewal due · 12 days" is "Membership renewal due" on one line and "· 12 days" on the next, never three lines.
- **Two lines at most:** badges, PT lines and "Membership … · PT …" take one or two lines. Package, sales rep and branch are cut at two lines, with the full text in a tooltip.
- **Pending:** every chip is on its own line, one under another, and all are shown (no "+N").
- **Actions:** Call and WhatsApp are on one row, with the main button (Collect payment / Renew / Follow-up) under them. "Collect payment" may wrap. "Follow-up" never breaks at the hyphen.
- **Long names:** a long name now wraps instead of being cut off.

**Sideways scroll:** the table still scrolls sideways, but less.

| Width | Original list | clients-plans | Now |
|---|---|---|---|
| 1280 | 721px | 0px | 266px |
| 1024 | 809px | 0px | 354px |

The PT column keeps at least 210px so "PT on hold · membership expired" fits on one line. Without that, it took three lines.

**Shots:**
- `before/` has `p1-list-original-*` (integration) and `p1-list-clients-plans-*`.
- `after/` has `p1-list-*`, plus `p1-list-right-*`, which is scrolled to the end to show Pending, Sales rep, Branch and Actions.

## Part 2. Timeline (mockup Part 8)

**Mockup:** the repo copy is updated from `4152711` to `695d5c2` (Part 10, the latest main) in its own commit. The timeline follows the mockup's `shared/profile.js` `timelinePanel` and `entryBox`, and the Part 8 screenshots.

The lead and client Timeline share one component.
- **Open follow-ups, pinned on top:**
  - each one shows "3rd Call · due …" and "For Priya SE · note";
  - the assignee gets Log outcome and Cancel;
  - a CM / RM / CEO on someone else's follow-up gets Close;
  - there is no overdue badge here; it stays in NEXT STEP.
- **Chips with counts:** All / Follow-ups / Notes / WhatsApp / Milestones.
- **Filter by role:** All, SE, MXM, CM, RM, CEO, System, plus any other role that has entries. A role with no entries is greyed out.
- **One vertical line:** it stops above and below each round icon and is never drawn behind it.
- **Icon colour by kind:**
  - blue: follow-up;
  - violet: PT, trial, quote or assessment;
  - green: sale, payment, renewal or message;
  - amber: note;
  - grey: owner or system;
  - red: lost.
- **One box per entry:** it starts with "Name ROLE" and the action ("Priya SE changed the owner"), with the details on the next line ("Rahul Gupta → Priya Shah · Rahul is on leave"). The name is never repeated below.
- **Outcome entries (Batch 2 data):**
  - first line: "talked · Interested" (badge), "didn't talk · No answer" or "couldn't call";
  - second line: "Call · 2nd follow-up · planned 28 Nov · done 3 days late";
  - then the note (quoted), or "Reason: …";
  - last line: "↻ Rescheduled the Call 27 Nov → 1 Dec", "› Next: Visit tomorrow" or "ⓘ No next follow-up · reason: …".
- **System lines:** smaller, grey, on a grey box ("System closed 1 follow-up · because owner changed · Call 29 Nov").
- **Cancelled or closed by a person:** "Neha CM cancelled the Visit planned 28 Nov", with "Reason: …" below.
- **Colour legend:** at the bottom.
- **New tokens:** `--color-violet` and `--color-violet-soft`, copied from the mockup's `tokens.css`. The timeline CSS is copied from the mockup's `styles.css`.

**Shots:**
- `p2-tl-lead`: the top, with pinned follow-ups (Close and Log outcome / Cancel).
- `p2-tl-lead-scrolled`: further down the lead's timeline.
- `p2-tl-lead-end`: the end, with the legend.
- `p2-tl-lead-role-se`: the SE role filter. It has no before-shot, because the old timeline had no role filter.
- `p2-tl-client`, `p2-tl-client-scrolled`, `p2-tl-client-end`: the same for a client.

The lead is real. Its timeline and follow-ups are faked in the browser so that every kind of entry shows. The client is fully faked.

### Data the API doesn't give (API not changed)

| Missing | Effect now |
|---|---|
| The role on a timeline row (`LeadTimelineItem` has `byUserId` only) | The role is looked up from `/leads/owner-options` for the person's branch, plus the signed-in user. Staff outside that list show no role tag and don't count under "Filter by role". Suggest: `byRoleShort` (today's role) on each row. |
| Who closed a follow-up (`FollowUpItem` has `closedByName`, no id) | Their role is matched by name, so two staff with the same name could get the wrong tag. Suggest: `closedByUserId` and `closedByRoleShort`, and `assignedToRoleShort` for "For Priya SE". |
| The outcome note on its own | The server adds the outcome note to the planned note ("plan · outcome"), so the quote shows both. Suggest: a separate `outcomeNote`. |
| A "couldn't call" flag | Recognised by the outcome's name, "Couldn't call". If the company renames it, it reads "didn't talk · <name>". |
| A system-closed batch | Each follow-up closed by the system is its own "System closed 1 follow-up" line. The mockup puts a batch on one line ("closed 3 follow-ups"), but the API has no batch id. |

## Tests

- **Part 1:** no spec changes.
- **Part 2:** 8 specs read the old one-line timeline text ("Lead created by Asha", "noted: …", "Asha talked · Interested · → Next: Call", the struck-through "closed by system" line and others). They now check the entry box:
  - convert, followup-lists, followups, leads, owner-change, profile, renew and trials: the head and the details line together (`.tl2-box` filtered by both);
  - convert and profile: notes through `.tl-quote`;
  - profile: system closures through `[data-entry].is-system`.

## Notes

- **Retaken 2026-12-02 after review:**
  - The first lead shots showed a real-looking mobile number.
  - All `p2-tl-lead*` shots, before and after, are now retaken with a test lead on +91 98765 01204. The client shots already used +91 98765 43210.
  - The code and branches did not change.

- The capture specs `e2e/visual/timeline.spec.ts` and `clients-plans.spec.ts` are local and not committed, as with earlier batches.
- The sticky Name and Ends-on cells have no row line between rows. This was already so on integration; it was not changed.
