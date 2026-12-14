# Release 1.1 hotfix: merge and tag

- **Merge:** origin/switch/release-1.1-icu (0ac52e4, made from tag release-1) merged into integration. Merge commit e6fd2b3, no squash. Pushed.
- **Conflict:** docs/PROGRESS.md only, where both sides added a line. Both lines kept.
- **Tag:** annotated `release-1.1` on e6fd2b3, message "Release 1.1 — app-local ICU hotfix for the test server". Pushed.
- **Check:** `dotnet build` of the server (Release) succeeded. I did not run the full test suites, as asked; SWITCH ran them on 0ac52e4 (.NET 566/566, Playwright 106/106).
- **Migration:** none. Shared DB not touched.
- **Not merged:** hydrogen/*, helium/*, the email branch.
