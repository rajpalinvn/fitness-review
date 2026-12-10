# Trainer screens and client portal on tablet / desktop (release 1)

- **Branch:** `design/trainer-client-desktop`, made from integration `12f7353`. It is pushed and not merged.
- **Scope:** UI only. There are no API or DB changes.
- **Widths checked:** 390, 768, 1024 and 1280.
- **Phone (under 768):** looks the same as before. The cards, the bottom tabs and the order of the cards are unchanged.
- **Mockup:** `features/trainer-app/` (#149, Part 18.1) and `features/client-app/` (#148, Part 17), at mockup commit `f4d72fb`.

## 1. Trainer screens (768 px and up)

From 768 the trainer screens use the staff list look: a page header, a filter row, then tables instead of cards.

**Sidebar**

| Width | Sidebar |
|---|---|
| Under 768 | Hidden; bottom tabs, as before |
| 768 to 1023 | 72 px icon rail; no bottom tabs, no menu button |
| 1024 and up | 220 px, with labels |

- Only trainers get this. A trainer here is anyone with PT sessions access and no Leads access.
- Staff sidebars are unchanged: the icon rail at 861 to 1024, and the menu button at 860 and under.

**Today** (`/`)
- **PT sessions today table:** Time, Client, Package, Status, Actions.
- **Trials today table:** Time, Client, Package, Status (Day N of M, plus Attended / Absent / Not logged), Actions.
- **Log day in the Trials table:** the action is Log day, or Edit day log once the day is logged. It uses the same Log day window as the Today list, and shows only when the API sends `canLog`.
- **No duplicate list:** from 768, Today no longer shows its own "Trials today" list for a trainer, because it would repeat this table. Under 768 that list still shows, as before.

**Actions in the session tables** (mockup `pinCell`)
- **Booked:** the PIN box, Mark done and Cancel, on one line.
- **Requested, asked by the client:** Decline, Accept and Cancel.
- **Requested, asked by the trainer:** "Waiting for the client" and Cancel.
- **PIN locked:** a "PIN locked" chip, and "The MXM unlocks it".
- **Other statuses:** "—".

**PT sessions** (`/pt/trainer`)
- A page header, then a filter row with the trainer picker (for managers) and the day switcher.
- Then the count chips, "Asked by clients" (shown only when there are requests), PT sessions and Trials.

**My clients** (`/pt/clients`)
- **Filter row:** search by name or client no., a filter, and "Showing N of M".
- **Filters:** All my clients, Low sessions (2 or fewer left), No session booked, PT ending in 15 days or less.
- **Table columns:**
  - Client: the name, then the branch and client no. under it.
  - PT package, with an On hold chip when it applies.
  - Sessions used / left: a small progress bar, "N used · M left", and a Low chip at 2 or fewer.
  - Next session: the date and time with its status chip, or "Not set yet".
  - PT ends.
  - Ask a session.

**Availability:** keeps its week view, as asked.

## 2. Client portal (768 px and up, mockup Part 17)

- **Top nav:** Home · Book · My sessions moves under the header from 768. Before, this happened only from 1024. The page is up to 1120 px wide.
- **Home** has two columns:
  - **Left:** the trainer's session requests, Next session with the PIN, and Waiting for the trainer.
  - **Right:** the member card with the status chip, My membership, PT sessions progress and Plans.
  - **Widths:** equal columns at 768; 3 : 2 from 1024.
  - **Phone:** one column, left then right, which keeps the same order as before.
  - **No PT:** a member without PT has only the right side, in one column.
- **Book:** the card is up to 760 px wide, the free slots form a grid with cells of at least 110 px, and "Ask for this session" is no longer full width.
- **My sessions:** Upcoming and Past are card grids, with cards of at least 280 px.

## 3. No horizontal scroll

The new spec checks every width (390, 768, 1024, 1280) for both of these:
- the page does not scroll sideways;
- no table scrolls sideways inside its box.

## API gaps

1. **Search My clients by mobile:** `GET /pt-sessions/my-clients` doesn't send the client's mobile, so the search covers the name and client no. only.
2. **My trials tab** (mockup): there is still no list of the trainer's PT trials. Only the selected day's trial days come with the trainer's day.
3. **Fitness form from the trainer's table:** not on these screens. The mockup's "Fitness form" sits in My trials, which has no API (see 2).
4. **From the last batch, still open:**
   - `requestedBy` has no documented values, so the screen uses `canAccept` instead.
   - There is no count of PIN tries left.
   - There is no client "Updates" feed, so Home has no Updates list.

## Tests

- **Web build:** passes.
- **`e2e/specs/trainer-screens.spec.ts`:** now covers 390, 768, 1024 and 1280.
  - **Trainer:**
    - Rows are cards under 768 and table rows from 768. The Trials table shows from 768.
    - Bottom tabs show only at 390. The sidebar is 72 px at 768 and 220 px with labels from 1024.
    - The PIN box and Mark done show only on the Booked session, on one line, and the PIN box is compact.
    - The client's request has Accept and Decline. The trainer's request says it is waiting for the client.
    - The four count chips show.
    - My clients: search with no match shows "No client matches these filters." Each of the three filters is checked against the seeded client, and "Showing 1 of 1" returns.
    - No page or table scrolls sideways.
  - **Client portal:**
    - The status chip reads "Active".
    - The tabs are at the bottom on a phone and directly under the header from 768.
    - Home has two columns side by side from 768, and one column on a phone.
    - My sessions cards sit side by side from 768 and stack on a phone.
    - Book opens. Nothing scrolls sideways.
- **Full suite:** 91 of 91 passed.

## Shots

`before/` and `after/` hold 28 files each. Each screen was shot at 390, 768, 1024 and 1280:

- `trainer-today`, `trainer-sessions`, `trainer-clients`, `trainer-availability`.
  - At 390 these are full-page shots. From 768 they are viewport shots, because the fixed sidebar breaks full-page captures.
- `client-home` (full page), `client-book`, `client-sessions`.
  - `client-book` after: the day is set to tomorrow so the free slots show; today's slots are all booked in the seed.

The seed has no PT trial day, so the Trials table shows its empty row. No shot shows the Log day button.
