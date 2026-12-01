# Profile left column (v2)

**Branch:** `design/profile-left-v2` `4971268`. It is made on top of `design/button-scale-v2` (`2ec597e`), which is made from integration `fd59a0f`. **Merge `design/button-scale-v2` first.** This branch replaces `design/profile-left`.

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024.
- `before/` is integration `fd59a0f`.
- `after/` is this branch, so it includes the button fixes.
- `cancel-trial` is Ishaan's lead profile, which has the most badges.

All shots are signed in as the CEO.

This is the v1 change, re-applied as is on the latest integration. The cherry-pick had no conflicts.
- **Facts (Owner, Source, Last activity, Client no):**
  - The label column fits its text (at least 72px). At 1024, "Change" stays beside the owner's name instead of dropping under it.
  - "Change" is the same size as the text beside it.
  - A thin divider sits above the facts.
  - "Unassigned" with Take / Assign wraps as one group.
- **Spacing:** every block in the column is 12px apart. The PT quote and "Transferred in" cards no longer add their own bottom margin.
- **Badges:** a badge never breaks inside itself. They wrap as whole pills with an even 4px gap.

## Files
- `design/styles.css` only: `.pd-kv`, `.pd-badges`, and `.pd-left > .callout`.

There are no API changes, and no new colors or fonts.
