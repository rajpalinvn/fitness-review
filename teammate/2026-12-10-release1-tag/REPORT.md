# Release 1 tag

- Annotated tag `release-1` on integration 0c7c14a, message "Release 1 — 2026-12-10, TUNNEL GO, BUILD Review 15+16". Pushed to origin.
- main was not updated. main is not the release branch here:
  - integration is the shared base, and branches merge into it, never into main (docs/contracts/branching.md).
  - main is protected and has not moved since 2026-11-18.
  - main is meant to be promoted by one integration -> main pull request.
- Not merged yet (next round): hydrogen/*, helium/*, the email branch.
- Shared DB not touched.
- integration head after the tag: one docs/PROGRESS.md commit on top of 0c7c14a. The tag stays on 0c7c14a.
