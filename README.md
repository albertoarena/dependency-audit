# dependency-audit

Checks dependency lock files every day and posts **new** security advisories to Slack.

- `.github/workflows/audit.yml`: reusable workflow. It reads the lock file at each repo's root (`composer.lock`, `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`), runs the matching audit, and posts advisories not posted before.
- `.github/workflows/daily.yml`: runs it at 06:00 UTC for the repos in `repos.txt`.
- `state.json`: advisories already posted. Written by the runs.

One Slack message per run, none when nothing is new. A repo that cannot be audited gets a warning line. A failed run posts a failure message.

## Use it from another repo

```yaml
jobs:
  audit:
    permissions:
      contents: write   # to commit state.json
    uses: albertoarena/dependency-audit/.github/workflows/audit.yml@<full commit SHA> # v1.0.0
    with:
      repos_file: repos.txt   # or repos: "owner/name" (one per line)
      dry_run: false
    secrets:
      SLACK_WEBHOOK_URL: ${{ secrets.SLACK_WEBHOOK_URL }}
      AUDIT_READ_TOKEN: ${{ secrets.AUDIT_READ_TOKEN }}   # optional, for private repos
```

- `AUDIT_READ_TOKEN`: fine-grained token, Contents read-only. Not needed for public repos.
- Pin a full commit SHA, not a tag. The audit script is inside `audit.yml`, so it always comes from the commit you pin.
- Other input: `state_path` (default `state.json`).

## Run it

- Dry run: Actions, "Daily dependency audit", "Run workflow". It prints the message and changes nothing.
- Local dry run: `scripts/run-local.sh` (needs `python3`, `composer`, `npm`, `gh`).

Releases are tagged `v1.x.y`. Tags are never moved.
