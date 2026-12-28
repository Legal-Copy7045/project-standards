#!/usr/bin/env bash
# Applies the standard's GitHub settings to every repository (STANDARD.md 1.3, 1.4, 1.5). Cloud Claude sessions
# can't change repository settings. Two ways to run it:
#   - from a phone or any browser: Actions -> "Apply repository settings" -> Run workflow
#     (.github/workflows/apply-repo-settings.yml; its top says how to set it up once);
#   - on your own computer, signed in to GitHub as the owner, as below.
#
# One-time set-up:
#   1. Install the GitHub CLI: macOS `brew install gh`; Linux: https://cli.github.com; Windows (PowerShell):
#      `winget install GitHub.cli`, then open a new PowerShell window. On Windows run this script with Git for
#      Windows' bash: & "C:\Program Files\Git\bin\bash.exe" tools/apply-repo-settings.sh --dry-run
#   2. `gh auth login` (GitHub.com, HTTPS, log in with a browser).
#
# Use:
#   bash apply-repo-settings.sh --dry-run                      # shows what it would change, changes nothing
#   bash apply-repo-settings.sh                                # applies it to every repository below
#   bash apply-repo-settings.sh --denylist ~/private-terms.txt # also sets PRIVACY_DENYLIST in each "privacy" environment
#   bash apply-repo-settings.sh owner/repo ...                 # only these repositories (e.g. a new project)
#
# The private-terms file stays on your computer: one regular expression per line, read by `gh secret set`, never
# printed. Running the script again is harmless (it updates what's there).
#
# Per repository: the default branch set to `main` (when the repository has one), Dependabot alerts and security updates, secret scanning with push protection, private
# vulnerability reporting, the `major-update` label; a "main" branch ruleset (pull request, `ci-result` must pass, no force pushes or deletion,
# repository admins may bypass), squash merging only, auto-merge on, branches deleted after merge, environments
# `privacy` (and `release-signing` for the firmware repos) limited to main, CodeQL default setup off, workflow token
# read-only by default; GitHub Pages published from GitHub Actions for the repositories in PAGES.
set -uo pipefail

OWNER="suspicious-goose"
REPOS=(gravity-controller Magic-bHAnds home-inventory MMM-KiaAccess HOA-Portal open-pitmaster watchgrapher radon-mitigation E-reader project-standards)
SIGNING=(gravity-controller Magic-bHAnds)          # also get a release-signing environment limited to main
PAGES=(watchgrapher E-reader)                      # also get GitHub Pages built by GitHub Actions (their installer
                                                   # site); the token needs the Pages permission for these
DEPLOYS=(open-pitmaster)                           # also get a deploy environment limited to main (its secrets
                                                   # are set by the owner with `gh secret set --env deploy`)
DIRECT_PUSH=(open-pitmaster)                       # a workflow pushes to main (the nightly data build), with a
                                                   # deploy key the ruleset lets through (GitHub Actions itself
                                                   # can't bypass a ruleset); the script creates the key

DRY=0; DENYLIST=""; ONLY=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1 ;;
    --denylist) DENYLIST="${2:?--denylist needs a file}"; shift ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    */*) ONLY+=("$1") ;;
    *) ONLY+=("$OWNER/$1") ;;
  esac
  shift
done
command -v gh >/dev/null || { echo "Install the GitHub CLI first (see the top of this file)."; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "Run 'gh auth login' first."; exit 1; }
[ -z "$DENYLIST" ] || [ -s "$DENYLIST" ] || { echo "$DENYLIST is missing or empty."; exit 1; }
targets=("${ONLY[@]:-}"); [ -n "${targets[0]:-}" ] || targets=("${REPOS[@]/#/$OWNER/}")

in_list() { local x="$1"; shift; for y in "$@"; do [ "$y" = "$x" ] && return 0; done; return 1; }
fails=0
step() {  # step "description" command...
  if [ "$DRY" = 1 ]; then echo "  would: $1"; return 0; fi
  if out="$("${@:2}" 2>&1)"; then echo "  ok:    $1"; else echo "  FAIL:  $1: $(echo "$out" | tail -1)"; fails=$((fails + 1)); fi
}
ruleset_json() {  # $1 = also let deploy keys bypass (1/0)
  local extra=""
  [ "$1" = 1 ] && extra=',{"actor_id":null,"actor_type":"DeployKey","bypass_mode":"always"}'
  cat <<JSON
{"name":"main","target":"branch","enforcement":"active",
 "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
 "bypass_actors":[{"actor_id":5,"actor_type":"RepositoryRole","bypass_mode":"always"}$extra],
 "rules":[{"type":"deletion"},{"type":"non_fast_forward"},
  {"type":"pull_request","parameters":{"required_approving_review_count":0,"dismiss_stale_reviews_on_push":false,
   "require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false,
   "allowed_merge_methods":["squash"]}},
  {"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":false,
   "do_not_enforce_on_create":false,"required_status_checks":[{"context":"ci-result"}]}}]}
JSON
}
environment() {  # environment repo name
  gh api -X PUT "repos/$1/environments/$2" --input - >/dev/null <<<'{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' || return 1
  gh api "repos/$1/environments/$2/deployment-branch-policies" --jq '.branch_policies[].name' 2>/dev/null | grep -qx main && return 0
  gh api -X POST "repos/$1/environments/$2/deployment-branch-policies" -f name=main -f type=branch >/dev/null
}
deploy_key() {  # a write deploy key for the workflow that pushes to main; the private half goes straight into the
  # NIGHTLY_DEPLOY_KEY secret and is deleted here, never shown. Kept when it already exists.
  gh secret list --repo "$1" --json name --jq '.[].name' | grep -qx NIGHTLY_DEPLOY_KEY && return 0
  local d; d="$(mktemp -d)" || return 1
  ssh-keygen -q -t ed25519 -N "" -C "nightly push" -f "$d/key" || { rm -rf "$d"; return 1; }
  gh repo deploy-key add "$d/key.pub" --repo "$1" --allow-write --title "nightly push (ruleset bypass)" >/dev/null &&
    gh secret set NIGHTLY_DEPLOY_KEY --repo "$1" < "$d/key" >/dev/null
  local rc=$?; rm -rf "$d"; return $rc
}
label() {  # the label dependabot-automerge puts on major updates
  gh api "repos/$1/labels/major-update" --silent 2>/dev/null && return 0
  gh api -X POST "repos/$1/labels" -f name=major-update -f color=d93f0b \
    -f description="A new major version: left for the weekly maintenance to judge" --silent
}
secret_scanning() {
  gh api -X PATCH "repos/$1" --input - --silent <<<'{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}'
}
secret_set() {  # reads the file on stdin, so the terms never appear on a command line
  gh secret set PRIVACY_DENYLIST --env privacy --repo "$1" < "$DENYLIST" >/dev/null
}
default_branch() {  # main becomes the default branch, so the ruleset (~DEFAULT_BRANCH) and releases follow it
  [ "$(gh api "repos/$1" --jq .default_branch)" = main ] && return 0
  gh api "repos/$1/branches/main" --silent 2>/dev/null || { echo "no main branch yet"; return 1; }
  gh api -X PATCH "repos/$1" -f default_branch=main --silent
}
pages() {  # GitHub Pages deployed by a workflow (actions/deploy-pages), not from a branch
  if gh api "repos/$1/pages" --silent 2>/dev/null; then gh api -X PUT "repos/$1/pages" -f build_type=workflow --silent
  else gh api -X POST "repos/$1/pages" -f build_type=workflow --silent; fi
}
ruleset() {  # ruleset repo bypass
  local id; id="$(gh api "repos/$1/rulesets" --jq '.[] | select(.name == "main") | .id' 2>/dev/null | head -1)"
  if [ -n "$id" ]; then ruleset_json "$2" | gh api -X PUT "repos/$1/rulesets/$id" --input - >/dev/null
  else ruleset_json "$2" | gh api -X POST "repos/$1/rulesets" --input - >/dev/null; fi
}

for repo in "${targets[@]}"; do
  name="${repo#*/}"
  echo "== $repo"
  gh api "repos/$repo" --jq .full_name >/dev/null 2>&1 || { echo "  skip:  not found or no access"; continue; }
  bypass=0; in_list "$name" "${DIRECT_PUSH[@]}" && bypass=1
  step "default branch 'main'" default_branch "$repo"
  before=$fails
  if [ "$bypass" = 1 ]; then step "deploy key NIGHTLY_DEPLOY_KEY for the workflow that pushes to main" deploy_key "$repo"; fi
  if [ "$fails" != "$before" ]; then
    echo "  skip:  ruleset (without the deploy key the workflow that pushes to main would stop)"
  else step "ruleset 'main': PR, ci-result required, no force push/deletion, admins bypass$([ $bypass = 1 ] && echo ', deploy keys bypass')" ruleset "$repo" "$bypass"; fi
  step "Dependabot alerts on" gh api -X PUT "repos/$repo/vulnerability-alerts" --silent
  step "Dependabot security updates on" gh api -X PUT "repos/$repo/automated-security-fixes" --silent
  step "secret scanning and push protection on" secret_scanning "$repo"
  step "private vulnerability reporting on" gh api -X PUT "repos/$repo/private-vulnerability-reporting" --silent
  step "label 'major-update'" label "$repo"
  step "squash merge only, auto-merge on, delete branches after merge" \
    gh api -X PATCH "repos/$repo" -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
      -F allow_auto_merge=true -F delete_branch_on_merge=true --silent
  step "environment 'privacy' limited to main" environment "$repo" privacy
  if in_list "$name" "${SIGNING[@]}"; then step "environment 'release-signing' limited to main" environment "$repo" release-signing; fi
  if in_list "$name" "${DEPLOYS[@]}"; then step "environment 'deploy' limited to main" environment "$repo" deploy; fi
  if in_list "$name" "${PAGES[@]}"; then step "GitHub Pages built by GitHub Actions" pages "$repo"; fi
  if [ -n "$DENYLIST" ]; then
    step "secret PRIVACY_DENYLIST in 'privacy'" secret_set "$repo"
  fi
  step "CodeQL default setup off" gh api -X PATCH "repos/$repo/code-scanning/default-setup" -f state=not-configured --silent
  step "workflow token read-only by default" \
    gh api -X PUT "repos/$repo/actions/permissions/workflow" -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false --silent
  # Old-style branch protection on the default branch would still require its own (old) checks: report it.
  branch="$(gh api "repos/$repo" --jq .default_branch 2>/dev/null)"
  if gh api "repos/$repo/branches/${branch:-main}/protection" --silent 2>/dev/null; then
    echo "  note:  old-style branch protection is still on ${branch:-main}: delete it in Settings -> Branches (the ruleset replaces it)"
  fi
done
echo
if [ "$DRY" = 1 ]; then echo "Dry run: nothing changed. Run again without --dry-run to apply."
elif [ "$fails" = 0 ]; then echo "Done: every setting applied."
else echo "Done with $fails failure(s) above. A CodeQL failure on a repository without code scanning is harmless; anything else, tell Claude the line."; fi
