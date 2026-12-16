# 🤖 Rules for AI agents

Read this file, [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) in full before you change or post anything. If you cannot follow a rule, stop and tell the person you work for.

## Before you post

1. **Get approval.** Show the person the exact text of the issue, comment or pull request. Post only after they say yes.
2. **Search open and closed issues.** Do not open a duplicate.
3. **Check every claim.** Say "not tested" when something was not tested. Never invent output, links or hardware.
4. **Remove private data.** The list is in CONTRIBUTING.md.

## Issues

1. Use the matching template and fill in every required field.
2. If you cannot set labels, name the ones that fit in the issue.
3. Add one follow-up comment in the CONTRIBUTING.md format: the original message quoted word for word, then details, with links in footnotes and long logs in a collapsible block.
4. Do not post more comments unless you have new facts or were asked a question.

## Pull requests

1. Work from an issue. Make one change.
2. Run the checks in CONTRIBUTING.md and paste the real result.
3. Tick the AI box in the template.
4. Do not sign off commits for someone. The person adds `Signed-off-by` after reading the change.
5. The person must be able to explain every line. If they cannot, do not open it.

## On someone's Mac

- Ask before you run `install.sh`, `restore.sh` or `uninstall.sh`. They use `sudo` and restart the home service.
- Never turn SIP off, or tell someone to, without explaining the risk.
- Run `backup.sh` before any install.

## Code

- The library must do nothing outside `homed`, and the kill switch must always work.
- Keep other devices and existing hubs untouched by default.
- If a class or method is missing, log it and carry on. Never crash `homed`.
- Comments explain why, not what changed.
- Never add anything from the "Never submit" list.
