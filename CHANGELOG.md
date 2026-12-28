# Changelog

## [1.7.5] - 2026-12-28
### Changed
- The GitHub account is now `suspicious-goose` (it was `Legal-Copy7045`). The templates, tools and repository list use
  the new name. Projects: change `uses: Legal-Copy7045/project-standards/...` to `suspicious-goose/...`; GitHub does
  not redirect those lines after a rename.

## [1.7.4] - 2026-12-28
### Fixed
- `goose-mark`: the goose has his original face back (eyes, cheek, nostril, feathers), with only the mouth and wing
  lines thicker so they print. Stray marks are gone and every outline is smooth. The example print file is rebuilt.
  Nothing changes for projects.

## [1.7.3] - 2026-12-28
### Fixed
- `goose-mark`: after the first real print, the goose's mouth and wing lines are thicker, his far eye and nostril have
  more room, and anything too fine for a 0.4 mm nozzle at 50 mm tall is gone, so no slits stay open. The example print
  file is rebuilt. Nothing changes for projects.

## [1.7.2] - 2026-12-27
### Added
- Global skill `goose-mark`: the owner's goose as print-ready outlines (whole, head, badge; four colors or one) with
  how to inlay, raise or engrave him on a 3D-printed part, and a tested example. The owner-defaults block points to it.
  Nothing changes for projects.

## [1.7.1] - 2026-12-18
### Added
- privacy.yml: `denylist_optional: true` lets the private-terms job pass with a warning while a repository's
  `PRIVACY_DENYLIST` secret hasn't been added (the other privacy checks still run). Off by default: a missing list
  still fails. A project that uses it records it under `exceptions:` (first: E-reader, at the owner's request).

## [1.7.0] - 2026-12-18
### Added
- E-reader (the e-paper Home Assistant dashboard firmware) in apply-repo-settings.sh and the weekly maintenance list.
- apply-repo-settings.sh sets `main` as the default branch (when the repository has a `main` branch) and turns on
  GitHub Pages built by GitHub Actions for the repositories in its new `PAGES` list (watchgrapher, E-reader). The
  owner adds **Pages: Read and write** to the REPO_ADMIN_TOKEN's permissions.

## [1.6.5] - 2026-12-16
### Security
- dependabot-automerge.yml (reusable and template caller): a run is trusted only when ALL of these hold, with no `||`:
  actor dependabot[bot], event pull_request, head repository is this repository, head branch `dependabot/...` (and,
  in the reusable workflow, CI succeeded). Before merging, the reusable workflow looks the PR up through the REST API
  and requires its author to be dependabot[bot], its head repository this one and its head the commit CI tested.
  Before, a run was trusted on `workflow_run.actor` alone, which can be spoofed in a public repository ("Dependabot
  confusion", Aikido scan; HOA-Portal 0.117). The step now uses `gh api` (REST) only.
### Added
- tests/check_automerge.py: checks each condition is present, that no `||` is used, that a genuine Dependabot run is
  accepted and each spoof (fork run, push or manual run, other branch, other or look-alike actor) is refused, and
  that the step confirms the author through the API. **Projects must** update their pin and caller condition.

## [1.6.4] - 2026-12-08
### Fixed
- `privacy.yml`: the adoption pull request of a new repository failed the privacy guard, because its default branch
  has no `.github/scripts/privacy_guard.py` yet. The workflow now runs the standard's own guard at the version the
  caller pinned (`job.workflow_repository` at `job.workflow_sha`) in that case, never the pull request's copy.

## [1.6.3] - 2026-12-08
### Added
- "Apply repository settings" workflow (`.github/workflows/apply-repo-settings.yml`): the owner applies the standard's
  GitHub settings from a phone or any browser (Actions -> Run workflow), with a fine-grained token kept in a
  `repo-admin` environment limited to main; dry run by default; optionally sets the private terms.
- radon-mitigation (ESPHome firmware) in apply-repo-settings.sh and the weekly maintenance list.

## [1.6.2] - 2026-12-01
### Added
- tools/check-private-terms.sh: shows per private term how often it matches in every repository (numbers, folders,
  counts; never the text), so an over-broad term can be made exact. STANDARD.md 1.4: private terms are exact real
  values, never a whole format (a format also matches made-up test data).

## [1.6.1] - 2026-11-30
### Security
- apply-repo-settings.sh switches on Dependabot alerts and security updates, secret scanning with push protection
  and private vulnerability reporting, creates the `major-update` label, and reports any old-style branch protection
  left on the default branch.

## [1.6.0] - 2026-11-30
### Changed
- How the standard changes: changes collect on `next` and are released monthly (security fixes at once); projects
  receive releases through the Monday maintenance and Dependabot's pin updates, not messages to every session.
  weekly-maintenance now brings each repository to the current standard in its one weekly maintenance PR.
- Full check (STANDARD.md 3.7): the age rule is 14 days (was 7); the owner reviews it on 1 March 2027.
- The `bugs` reviewer runs on Sonnet; the two security reviewers stay on the session's model.
- weekly-maintenance uses `gh api` REST (the built-in GitHub MCP tools are retired).
### Added
- apply-repo-settings.sh: a `deploy` environment limited to main for open-pitmaster (its Worker deploy).

## [1.5.5] - 2026-11-30
### Fixed
- regression-kit standard.py 1.5.5: `full-check-due` counts material changes since the newest full check (or the last
  release, whichever is newer), and a full check recorded for the current VERSION covers it, so the fixes made after a
  full check no longer ask for another one (reported by MMM-KiaAccess).

## [1.5.4] - 2026-11-30
### Fixed
- regression-kit standard.py 1.5.4: `log --full-check` replaces a plain row written for the same commit on the same
  day instead of being dropped, so `full-check-due` sees the full check (reported by MMM-KiaAccess).

## [1.5.3] - 2026-11-29
### Fixed
- gitleaks.yml: fails with a clear error when `.gitleaks.toml` uses `[[allowlists]]`, which the pinned gitleaks
  8.24 silently ignores (reported by HOA-Portal); STANDARD.md 1.4 says allowances go in one `[allowlist]` table.

## [1.5.2] - 2026-11-29
### Fixed
- apply-repo-settings.sh: GitHub Actions can't bypass a ruleset (HTTP 422), so a repository whose workflow pushes to
  main (open-pitmaster) gets a write deploy key instead: created by the script, private half straight into the
  NIGHTLY_DEPLOY_KEY secret, and the ruleset lets deploy keys through.

## [1.5.1] - 2026-11-29
### Fixed
- .gitattributes: scripts keep Unix line endings when cloned on Windows, so `apply-repo-settings.sh` runs in Git Bash.
- apply-repo-settings.sh: the Windows instructions (Git Bash path, PowerShell).

## [1.5.0] - 2026-11-29
### Added
- tools/apply-repo-settings.sh: the owner applies the GitHub settings to every repository in one run on their own
  computer (`--dry-run`; `--denylist FILE` sets PRIVACY_DENYLIST from a local file via stdin): a "main" ruleset
  (pull request, `ci-result` required, no force push or deletion, admins bypass; GitHub Actions bypass where a
  workflow pushes to main), squash-only merging with auto-merge, `privacy`/`release-signing` environments limited to
  main, CodeQL default setup off, read-only workflow token.
- Every new session's first action is to prompt the owner to run `/adopt-standard`, saying whether the repository is
  missing the standard, behind or current (owner defaults, STANDARD.md 4).
### Changed
- Weekly maintenance records go to project-standards through a PR (main requires `ci-result`), not a direct push.

## [1.4.0] - 2026-11-29
### Added
- STANDARD.md 3.7: when a full check is required before a release: newest one over 7 days old, 5+ releases since,
  material paths touched (`material_paths` in profile.yaml), or a major release; dependency-only maintenance releases
  are exempt from the first two. `run.py full-check-due [--maintenance]` (regression-kit 1.4.0) decides; section 4,
  the owner defaults, adopt-standard and weekly-maintenance use it.

## [1.3.0] - 2026-11-29
### Security
- dependabot-automerge.yml now runs after CI (`on: workflow_run` in the caller) and merges only when `ci-result`
  passed on the PR's exact commit, checking it itself. Before, `gh pr merge --auto` merged at once wherever
  branch protection didn't yet require `ci-result` (a Dependabot PR merged with CI failing). **Projects must replace
  their caller with templates/.github/workflows/dependabot-automerge.yml and pin v1.3.0.**
### Added
- STANDARD.md 1.5 and weekly-maintenance: lock files Dependabot can't regenerate (uv / pip-compile with options)
  stay out of Dependabot; the project's `relock:` command in .github/standard.yaml is run by the weekly maintenance.

## [1.2.2] - 2026-11-27
### Security
- gitleaks.yml: the image is pinned by digest (new input `image`, must be tag@sha256:...), and `.gitleaks.toml` is
  always read from the default branch, so a pull request can't allowlist its own leak; the checkout is mounted read-only.
- STANDARD.md 1.5: container images run from workflow steps are pinned by digest and listed in `.github/upstreams.yaml`.

## [1.2.1] - 2026-11-27
### Fixed
- gitleaks.yml: findings are listed in the step summary (rule, file, line, commit; secrets redacted) with a redacted
  JSON report kept 3 days, instead of only "leaks found: N".

## [1.2.0] - 2026-11-27
### Changed
- Findings (STANDARD.md 3.6, owner defaults, regression/walkthrough/full-check/weekly-maintenance skills): the run
  stays an independent, read-only check; afterwards every finding with a clear fix goes into the next release without
  asking. The owner is asked only when a fix is uncertain, weakens a security setting, changes a legal or governance
  rule, or merges or removes pages. Summaries say which findings will be fixed and which need the owner.
- HOA-Portal is public; the maintenance list no longer marks it private.

### Fixed
- regression-kit standard.py 1.2.0: `log` never adds a second row for the same commit (with --full-check, projects
  that write their own walkthrough row got two).

## [1.1.0] - 2026-11-27
### Changed
- The standard is a baseline, not a ceiling: a project keeps a more advanced version of any concept and lists it
  under `beyond:` in .github/standard.yaml (STANDARD.md, adopt-standard, owner defaults, standard.yaml template).

### Added
- watchgrapher and open-pitmaster in the weekly maintenance (Sunday 03:47 UTC CI slot).

## [1.0.0] - 2026-11-27
### Added
- The project standard (STANDARD.md): one CI profile for public and private repositories, releases from a merged
  VERSION bump, deployment per project type, the regression/walkthrough/full-check contract, working rules for Claude
  sessions, weekly maintenance with a weekly report for the owner.
- Reusable workflows: privacy guard, gitleaks, CodeQL, release, Dependabot auto-merge.
- Templates: ci.yml, codeql.yml, dependabot-automerge.yml, dependabot.yml, changes.py, check_versions.py,
  release_notes.py, privacy_guard.py and their config files.
- Regression kit: standard.py (briefs, full/delta security audit, reports, logs, summary, manual results), run.py
  for command-based stages, profile, catalogue, claims and manual examples, findings schemas.
- Global Claude skills: regression, walkthrough, full-check, adopt-standard, weekly-maintenance; install.sh.
- tools/upstreams.py: newer releases of versions Dependabot doesn't track.
