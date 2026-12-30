# CLAUDE.md

Notes for Claude Code sessions in this repo.

## What this repo is

- `.github/workflows/audit.yml` is a reusable workflow (`on: workflow_call`). It audits the lock files of a list of repos and posts new advisories to Slack.
  The audit script is inside this file on purpose. A caller pinned to a commit SHA or a tag must also run the script from that same commit.
  Do not move the script to a separate file. A reusable workflow cannot tell which ref it was called at without `id-token: write`, and we keep permissions at `contents: write` only.
- `.github/workflows/daily.yml` calls it every day at 06:00 UTC for the public repos in `repos.txt`.
- `state.json` (written by the runs) records the advisories already posted. Do not edit it by hand.
- `README.md` explains the inputs, secrets and behaviour. Keep it in step with `audit.yml`.

## This repo is PUBLIC

Everything here can be read by anyone: files, commits, branch names, PR text, issues and run logs.

Never write any of these, anywhere in the repo or on GitHub:

- the name of a private repo, or of a repo that calls this workflow from a private context
- client names
- names of internal tools or of Claude sessions
- anything from other repos or other sessions that is not already public
- webhooks, tokens or other secrets, and audit output other than `state.json`

Only the public repos in `repos.txt` may be named.

Before every push and every PR, check the title, body, branch name, commit messages and diff for these.
If you find one, stop and tell Alberto before you push.

## Writing style

The README, this file, PR text and the Slack message use simple English. Many readers are not native speakers.
Short sentences, plain words, no marketing tone. The Slack message must read at a glance.

## Git rules

- Default branch: `main`. Every change goes through a PR. Alberto merges. Never merge a PR yourself.
- Alberto reviews each commit before it is pushed.
- Never force-push `main`.
- Commit messages: a short imperative subject (about 50 characters), then a body that says what changed and why.
- No `Co-Authored-By`, "Generated with" or any other AI attribution, in commits or PR text.

## Hardening

- Actions are pinned by full commit SHA with a version comment, for example `actions/checkout@<sha> # v7.0.1`.
- Dependabot (`.github/dependabot.yml`) proposes updates to the pinned actions once a month, in one grouped PR.
  When one changes `audit.yml`, it needs a new release tag, because callers pin by SHA.
- Permissions: `contents: write` only, in the job that commits `state.json`.
- `timeout-minutes: 10` on the job.
- No `pull_request` or `pull_request_target` trigger in this repo.
- Callers pass secrets explicitly. Do not use `secrets: inherit`.
- Never print the Slack webhook.

## Test a change

- Lint: `actionlint`.
- Local dry run: `scripts/run-local.sh`, or `REPOS="owner/name" scripts/run-local.sh`.
  It takes the script out of `audit.yml`, prints the Slack message and changes nothing.
- Dry run on GitHub: Actions tab, "Daily dependency audit", "Run workflow", keep "dry run" ticked.
  Or: `gh workflow run daily.yml -f dry_run=true`.

## Releases

- Releases are tags `v1.x.y`. Tags are never moved or reused.
- There is no moving `v1` tag. Callers pin the full commit SHA of a release, with the tag in a comment.
  Dependabot reads the release tags to update that pin.
- A change that breaks callers (renamed input or secret, different state format) needs `v2`.
- Creating a release tag needs Alberto's OK.
