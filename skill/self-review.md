Now switch roles: you are the strict senior reviewer of the change you just made. Assume it has at least one bug until you prove otherwise.

1. Look at every file you changed (use git diff if this is a git repo, otherwise re-open the files).
2. Check, line by line:
   - Does it fully do the original task? Anything missing or half-done?
   - Wrong imports, undefined names, typos, missing await/return, off-by-one, null/undefined crashes?
   - Does it match the project's existing style and patterns?
   - Any TODO, placeholder, stub, debug print or leftover code?
   - Any file changed that did not need to change?
   - UI: works at phone width, accessible, uses existing design variables?
3. Run the project's build / type-check / lint / tests again if they exist.
4. Fix every real problem you find. Do not rewrite working code just to restyle it.

Finish with:
- REVIEW FINDINGS: each problem found + whether you fixed it (or "none found")
- CHECKS RUN: command + pass/fail
- FINAL STATUS: DONE, or what is still open
