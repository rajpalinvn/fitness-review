# Trainer screens, client portal and Clients actions (Phase 1)

- **Branch:** `design/trainer-screens`, made from integration `1cf0bf5`. It is pushed and not merged.
- **Scope:** UI only. There are no API or DB changes.
- **Widths checked:** 390, 1024 and 1280.
- **Test data:** mobiles only in the +91 98765 range.
- **Phase 2:** the desktop layout follows when mockup Part 17 is pushed.

## 1. Trainer screens (mockup `features/trainer-app/`)

**Menu**
- The trainer now has four menu items: Today, PT sessions, My clients and Availability.
- On a phone (860px and under) they show as bottom tabs; wider screens use the sidebar.
- Who counts as a "trainer" here: anyone with PT sessions access and no Leads access.
- Managers with PT access (CEO, MXM) keep their sidebar as it was and still reach these pages from Today and Settings. Adding a PT group for them broke 6 tests that check sidebar lists and links, so it was left out. The top bar now names the pages ("PT sessions", "PT clients").

**Today**
- The "Leads and follow-ups aren't part of your role" box no longer shows for trainers. It still shows for other roles without Leads.
- In its place, the trainer sees today's PT session cards, with the same actions as the PT sessions page.

**PT sessions** (`/pt/trainer`)
- The tables are replaced by cards. Each card shows: time · client, package, a status chip, and a notices count.
- **Booked:** a PIN box and a Mark done button.
- **Requested by the client:** Decline and Accept.
- **Requested by the trainer:** the line "Waiting for <client> to accept".
- **Cancel session:** on its own line on each card.
- **Other cards:** after a session is over, the card shows "Trainer paid: Yes / No".
- **PIN locked:** the card shows a callout.
- **Day switcher:** ‹ date › buttons, plus a Today button when another day is shown.
- **Counts:** the trainer session count is now a row of compact chips: Paid · Done · No-show paid · Late cancel paid (Trainer miss paid only when it is above 0).
- **Asked by clients:** the client requests for other days show as cards under that heading.
- **PT trial days:** show as cards.

**My clients** (`/pt/clients`, a new route that reuses the same page)
- Each client is a card with a session bar (Used · Usable now · On hold · Locked) and the text "N used · M left".
- The card also shows the next session, the PT end date, the branch, the client no. and **Ask a session**.

**Availability**
- Unchanged, apart from the layout: the day cards sit in a grid from 1024 up.

## 2. Client portal (`/client`, mockup `features/client-app/`)

- **Bug fixed:** the name card showed the raw text "badge badge-success". It now shows a status chip: Active, Renewal due, Expired or Ex-client.
- **Header** (as in the mockup):
  - The title is the open tab (Home / Book / My sessions).
  - Under it: gym · member name.
  - Log out is now an icon button.
- **Tab icons:** they now match the mockup (Home, Book +, My sessions).

## 3. Clients list › Actions (mockup `features/clients/`)

- Call and WhatsApp are bordered icon buttons, side by side.
- The main action (Collect payment / Renew / Follow-up) sits directly under them, on one line. Before, the main action wrapped onto two lines.
- Checked at 1280 and 1024.

## 4. Responsive build, ready for Part 17

- Every width uses the same components; only the CSS changes the layout.

| Screen | Phone (≤ 860) | 1024 and up |
|---|---|---|
| Trainer navigation | Bottom tabs | Sidebar |
| Session and client cards (`.tr-grid`) | One column | Grid, min 320px per column (from 700px) |
| Client portal tabs | Bottom | Under the header, as a tab row |
| Client portal Home cards | One column | Two columns, max width 1040px |
| Availability day cards | One column | Grid |

- The desktop layout from Part 17 should only need changes to these CSS rules: `.tr-*`, `.app-tabs`, `.mapp-wide` and `.mapp-grid`.

## API gaps

The mockup shows these, but the API does not support them:

1. **My trials tab** (mockup): the trainer's PT trials, each with a day log (Log / Edit) and the fitness form.
   - The trainer-day API sends the day's trial days, but has no "my trials" list.
   - Their log status shows read-only on the cards; Log this day is not on the trainer screens.
2. **Who asked for a session:** the API sends `requestedBy` as a number with no documented values. The screen goes by `canAccept` instead:
   - If the trainer can accept, the client asked.
   - Otherwise, the card says it is waiting for the client.
3. **PIN on a Requested session:** the mockup lets the trainer type the PIN on a Requested session (accept + done in one step), and the API allows it (`canEnterPin`). As asked, the screen shows the PIN box only on Booked cards.
4. **Wrong-PIN tries left:** the API has `pinLocked` but no count of tries left, so a wrong PIN shows the API's error message only.
5. **Trainer bell:** the mockup's trainer bell counts unread notices. The app's shared bell is used.
6. **Client app "Updates" list:** the mockup's last 5 notices on Home. There is no client notices endpoint.
7. **Status chip colours:** Requested and Booked use the same blue chip (shared `PT_STATUS` map). If they should differ, that is a one-line change that also affects the profile's PT tab.

## Tests

- **Web build:** passes.
- **New `e2e/specs/trainer-screens.spec.ts`:**
  - **Trainer at 390, 1024 and 1280:**
    - Today shows the session cards and no role note.
    - Bottom tabs appear only at 390.
    - Only the Booked card has the PIN box and Mark done; the client's request has Accept.
    - The four count chips show.
    - The My clients card has the bar, the next session and Ask a session.
    - No page scrolls sideways.
  - **Client portal at 390, 1024 and 1280:** the status chip reads "Active" with the success style, the raw class text is gone, and nothing scrolls sideways.
  - **Clients Actions at 1280 and 1024:** the icons are on one line, the main action is directly under them and on one line, and nothing scrolls sideways.
- **New `e2e/support/trainer-seed.ts`:** a trainer's day with one Booked session, one the trainer asked for and one the client asked for.
- **Full suite:** 89 of 89 passed.
- **Changed `access.spec.ts`:** the Trainer's sidebar check now expects PT sessions, My clients and Availability before Branches.

## Shots

`before/` and `after/` hold 25 files each:

- `trainer-today`, `trainer-sessions`, `trainer-clients`: 390 / 1024 / 1280, full page.
  - Before, `/pt/clients` did not exist, so `trainer-clients` there shows "Page not found".
  - In full-page shots, the phone bottom tabs show where the screen ended, not at the bottom of the image.
- `trainer-availability`: 390 / 1024 / 1280.
- `client-home` (full page), `client-book`, `client-sessions`: 390 / 1024 / 1280.
- `clients-list`, `clients-actions`: 1280 / 1024. `clients-actions` is scrolled to the Actions column.
