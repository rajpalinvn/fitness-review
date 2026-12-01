# Demo polish · daily screens at 1280 and 1024

**Branch:** `design/demo-polish` `c02fc0e`, made from integration `44928b7`. Not merged.

**Checks:** web build, full Playwright suite (64/64), and shots at 1280 and 1024.

**Shots:** `before/` is integration `44928b7`; `after/` is this branch. Each screen was opened as the CEO:
- Today, Leads and Clients;
- the lead profile;
- Convert (step 1, and corporate entry);
- the client profile, Collect payment, and Renew.

## Fixed
**Client profile → Next step card:** the pills wrapped inside themselves. "Key fob pending" broke onto two lines, and "Payment due · ₹14,000 by 1 Dec 2026" became a three-line blob. At 1024 it also ran past the card's edge once it was kept on one line.
- Pills now stay on one line. A pill's note or link ("Assign comes with fob stock", "Collect payment") wraps under it when the card is narrow.
- The payment line is now a short "Payment due" pill, then the amount and date as text ("₹14,000 by 1 Dec 2026"), then Collect payment.
- `convert.spec.ts` now checks the pill text and the amount separately.

Files: `pages/clients/ClientProfile.tsx` and `.ns-pending` in `design/styles.css`. There are no new colors or fonts, and no API changes.

## Checked, nothing broken
- **Today:** 11 cards, so at 1280 "Flagged payments" sits alone on a third row. It is not broken. If we want the rows even, that is a choice for the mockup.
- **Leads:** fine at both widths.
- **Lead profile:** fine at both widths.
- **Convert and Renew:** fine at both widths.
- **Collect payment:** fine at both widths.
- **Clients:** the table is wider than the screen at 1280 and 1024, so it scrolls sideways with Name and Ends on fixed (as designed). Branch and Actions are off to the right until you scroll. The filter placeholder "Filter: name, mobile, email, client no, FF ID" is cut off in its box.

## Not started
The global search (Ctrl K) is not on integration yet (`44928b7`). I'll polish its look to the mockup's top-bar search and command palette when it lands.
