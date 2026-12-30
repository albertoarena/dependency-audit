# dependency-audit

A daily check of dependency lock files for known security advisories.
It posts only the **new** advisories to Slack.

This repo has two parts:

1. **A reusable workflow**, `.github/workflows/audit.yml`. Other repos can call it.
2. **A daily audit of public repos**, `.github/workflows/daily.yml`. It audits the repos in `repos.txt`.

## What it does

For each repo in the list, it downloads only the lock file and its manifest from the repo root.
It does not clone the repo. Then it runs the audit tool for that lock file:

| Lock file           | Command                                                        |
|---------------------|----------------------------------------------------------------|
| `composer.lock`     | `composer audit --locked --format=json`                        |
| `package-lock.json` | `npm audit --package-lock-only --json`                         |
| `yarn.lock`         | `yarn audit --json` (Yarn 1) or `yarn npm audit --json` (Yarn 2+) |
| `pnpm-lock.yaml`    | `pnpm audit --json`                                            |

A repo with more than one lock file gets more than one audit.
Composer "abandoned package" notices are not reported. They are not security advisories.

The advisories already posted are kept in `state.json` in the calling repo.
Each run posts only advisories that are not in that file, then commits the updated file.
When the audit no longer reports an advisory, it is removed from the file.
So if it comes back later, it is posted again.

## The Slack message

- One message per run. No message when there is nothing new.
- Every line names the repo, the package, the installed version, the severity, the title and a link.
- If the list is too long, the message shows counts per repo and the most severe items.
  The full list is in the run summary on GitHub.
- A repo that cannot be audited (missing file, no access, tool error) gets a warning line.
  The other repos are still audited.
- If the whole run fails, a short failure message is posted. A day without a message means "nothing new", not "it did not run".

## Use it from another repo

```yaml
name: Daily dependency audit

on:
  schedule:
    - cron: "0 6 * * *"
  workflow_dispatch:
    inputs:
      dry_run:
        type: boolean
        default: true

permissions: {}

jobs:
  audit:
    permissions:
      contents: write
    uses: albertoarena/dependency-audit/.github/workflows/audit.yml@<full commit SHA> # v1.0.0
    with:
      repos_file: repos.txt
      dry_run: ${{ github.event_name == 'workflow_dispatch' && inputs.dry_run }}
    secrets:
      SLACK_WEBHOOK_URL: ${{ secrets.SLACK_WEBHOOK_URL }}
      AUDIT_READ_TOKEN: ${{ secrets.AUDIT_READ_TOKEN }}
```

Inputs:

| Input        | Default      | Meaning                                                                |
|--------------|--------------|------------------------------------------------------------------------|
| `repos`      | empty        | Repos to audit, one `owner/name` per line. If empty, `repos_file` is read. |
| `repos_file` | `repos.txt`  | File in the calling repo with one `owner/name` per line. `#` starts a comment. |
| `state_path` | `state.json` | File in the calling repo that records the advisories already posted.   |
| `dry_run`    | `false`      | Print the Slack message in the log instead of posting it. Nothing is committed. |

Secrets (pass them explicitly, as above):

| Secret              | Required | Meaning                                                              |
|---------------------|----------|----------------------------------------------------------------------|
| `SLACK_WEBHOOK_URL` | yes      | Slack incoming webhook.                                               |
| `AUDIT_READ_TOKEN`  | no       | Fine-grained token with **Contents: read-only** on the repos to audit. Needed only for private repos. |

The caller must give the job `contents: write`, so the run can commit `state.json`.

The audit script is inside `audit.yml`, not in a separate file.
So a caller always runs the script from the same commit as the workflow it calls.

Pin the full commit SHA of a release, with the tag in a comment, as above.
A tag can be moved, but a SHA cannot. This matters most when you pass `AUDIT_READ_TOKEN`.
Dependabot (`github-actions` updates) can keep the pin up to date from the release tags.

## Run it

- **Dry run:** Actions tab, "Daily dependency audit", "Run workflow", keep "dry run" ticked.
  The Slack message is printed in the log and in the run summary. Nothing is posted or committed.
- **Real run by hand:** the same, with "dry run" not ticked.
- **On your machine:** `scripts/run-local.sh`, or `REPOS="owner/name" scripts/run-local.sh` for one repo.
  It is always a dry run. It needs `python3`, `composer`, `npm` and the GitHub CLI (`gh`).

## Other details

- Schedule: every day at 06:00 UTC.
- One job audits all repos one after another. GitHub rounds each job up to a whole minute, so one job costs less than many.
- Only one run at a time per calling repo, so two runs never change `state.json` at the same time.
- GitHub turns off scheduled workflows after 60 days without activity in a public repo.
  If there was no commit in the last 30 days, the run commits a small file, `.github/heartbeat`.
- Releases are tagged `v1.x.y`. Tags are never moved. There is no moving `v1` tag.
