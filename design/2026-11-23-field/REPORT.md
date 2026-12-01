# Audit batch 5 · One Field component

**Branch:** `design/field` `28dad4d`, made from integration `1867ec3`. Not merged.

**Checks:** web build, full Playwright suite (63/63), and shots at 1280 and 1024.

**Shots:** `before/` is integration `1867ec3`; `after/` is this branch.
- `anon-*` are the Log in, Forgot password and Set a new password screens.
- `ceo-*` are Change password and the Branch, Lost reason and Package drawers.
- `ceo-package-errors-*` shows the Package drawer after clicking Save with empty fields.

## What changed
There is now one field component, `components/Field.tsx`, in the mockup's form:
- the label, with the red `*` (`.req`) when the field is required;
- the control;
- then the error or, when there is no error, the hint;
- then an optional action, such as "+ Add region".

It is used in:
- **`Form.tsx`:** every text, number and select field of the settings forms (Branch, Staff, Lead source, Lost reason, Trainer type, Region, Tax category and others).
- **Auth pages:** Log in, Forgot password, Set a new password and Change password.
- **Packages:** every labelled field. The page's own `err()` helper is gone.

The two required markers are now one. The older `.required` class is removed, and every required marker uses the mockup's `.req`.

Labels now point to their control by `htmlFor`/`id`. Before, Form.tsx wrapped the input in the label. Tests that find fields by label still pass.

## Small visible differences
- **Password rule hint** (Set a new password, Change password): it now uses the field hint size (xs), like every other form, instead of the larger card text.
- **Field errors** (for example "Enter a name." in Packages): they sit right under the control, like a hint, instead of with an extra 8px gap above and below. The new `.field > .error { margin: 0 }` rule applies to every field-level error. Form-level errors keep their spacing.
- **Auth forms:** spacing is unchanged (`.auth-form .field` now sets the label-to-input gap itself).

There are no new colors or fonts, and no API or data changes.

## Not in this batch
Lead, Client, Convert and dialog fields still write the mockup markup by hand (`div.field` > `label` + `.req`). They already look the same. Moving them to `<Field>` can follow screen by screen if wanted.
