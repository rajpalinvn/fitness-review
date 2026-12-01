# Profile left column (lead and client)

**Branch:** `design/profile-left` `bd6e5ed`. It is made on top of `design/button-scale` (`701e240`), because both change the profile's action stack. **Merge `design/button-scale` first.**

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024.
- `before/` is integration `8fd54d1`.
- `after/` is this branch, so it includes the button fixes.
- The `cancel-trial` shots are Ishaan's lead profile, which has the most badges.

All shots are signed in as the CEO.

## Fixed
- **Facts (Owner, Source, Last activity, Client no):**
  - At 1024, the label column was a fixed 100px, so "Change" dropped onto its own line under the owner's name. The label column now fits its text (at least 72px), so the value and "Change" stay on the label's line.
  - "Change" is now the same size as the text beside it. Before, it was smaller.
  - "Unassigned" with Take / Assign wraps as one group beside the label, never under it.
  - A thin divider now separates the facts from the cards above.
- **Spacing:** the gap above and below the PT quote card was about 24px, while every other gap was 12px. The card's own bottom margin was adding to the column gap. Every block in the column is now 12px apart. This also covers the "Transferred in" card.
- **Badges:** a badge never breaks inside itself. They wrap as whole pills with an even 4px gap, for example "Passing by" moving to the second row at 1024.

## Files
- `design/styles.css`: `.pd-kv`, `.pd-badges`, and `.pd-left > .callout`.

This is CSS only. There are no API changes, and no new colors or fonts.
