#!/usr/bin/env bash
# PreToolUse(Bash) guard for zignal-repos git rules:
#   1. git commit on main/master/develop -> deny (cut a branch first)
#   2. new branch not named like a ticket key (ZEN-3049) -> ask
#   3. git add of a secrets file, or git commit with one staged -> deny
# PostToolUse(Bash): after `gh pr create` prints a PR URL, tell Claude to remove
#   the worktree or switch the checkout back to the PR's base branch.
input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
event=$(jq -r '.hook_event_name // empty' <<<"$input")
[[ "$cmd" == *git* || "$cmd" == *gh* ]] || exit 0

reply() { # $1=deny|ask $2=reason
  jq -n --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:$d,permissionDecisionReason:$r}}'
  exit 0
}

# Repo dir: `git -C <dir>` wins, then a leading `cd <dir>`, then the session cwd.
# shortcut: reads only the first -C/cd in the command, upgrade if chained multi-repo commands show up.
dir=$cwd
if [[ "$cmd" =~ git[[:space:]]+-C[[:space:]]+([^[:space:];&|]+) ]]; then dir=${BASH_REMATCH[1]}
elif [[ "$cmd" =~ (^|[;&|][[:space:]]*)cd[[:space:]]+([^[:space:];&|]+) ]]; then dir=${BASH_REMATCH[2]}
fi
dir=${dir/#\~/$HOME}; dir=${dir//\"/}; dir=${dir//\'/}
[[ "$dir" = /* ]] || dir="$cwd/$dir"

if [[ "$event" == PostToolUse ]]; then
  [[ "$cmd" =~ gh[[:space:]]+pr[[:space:]]+create ]] || exit 0
  [[ "$(jq -r '.tool_response | tostring' <<<"$input")" =~ github\.com/[^[:space:]\"]+/pull/[0-9]+ ]] || exit 0
  base=""
  [[ "$cmd" =~ (--base|-B)[[:space:]=]+[\"\']?([^[:space:]\"\';&|]+) ]] && base=${BASH_REMATCH[2]}
  [[ -n "$base" ]] || base=$(git -C "$dir" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)
  base=${base#origin/}
  top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || exit 0
  if [[ "$(git -C "$dir" rev-parse --absolute-git-dir)" != "$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir)" ]]; then
    main=$(git -C "$dir" worktree list --porcelain | awk 'NR==1{print $2}')
    msg="PR created from worktree $top. Remove it now: if this session entered it with EnterWorktree, call ExitWorktree with action \"remove\"; otherwise run: git -C $main worktree remove $top. Then make sure $main is on $base (git -C $main checkout $base)."
  else
    msg="PR created. Switch $top back to its default branch now: git -C $top checkout $base"
  fi
  jq -n --arg m "$msg" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$m}}'
  exit 0
fi

# release_/hotfix_/build_/jit_ prefixes stay: CI deploys key off them.
ticket='^([A-Z][A-Z0-9]+-[0-9]+|(release|hotfix|build|jit)_.+)$'
new_branch=""
if [[ "$cmd" =~ git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+(checkout|switch)[[:space:]]+-[bBcC][[:space:]]+([^[:space:];&|]+) ]]; then
  new_branch=${BASH_REMATCH[3]}
elif [[ "$cmd" =~ git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+branch[[:space:]]+([^-[:space:];&|][^[:space:];&|]*) ]]; then
  new_branch=${BASH_REMATCH[2]}
fi
if [[ -n "$new_branch" && ! "$new_branch" =~ $ticket ]]; then
  reply ask "Branch '$new_branch' is not a ticket key. Name branches by the ticket key alone, e.g. ZEN-3049, and use the same name in every repo the ticket touches. No ticket: ask the user for the name."
fi

# Secret files: .env* (templates excepted), credentials.json, settings.local.json.
secrets() { grep -E '(^|/)(\.env($|\.)|credentials\.json$|settings\.local\.json$)' | grep -vE '\.env\.(example|sample|template)$'; }
if [[ "$cmd" =~ git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+add[[:space:]]+([^;&|]*) ]]; then
  hit=$(tr ' ' '\n' <<<"${BASH_REMATCH[2]}" | tr -d "\"'" | secrets | head -1)
  [[ -n "$hit" ]] && reply deny "'$hit' looks like a secrets file. Leave it out of git."
fi

if [[ "$cmd" =~ git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit([[:space:]]|$) ]]; then
  # Catches files staged by `git add .` or `git add -A`.
  hit=$(git -C "$dir" diff --cached --name-only 2>/dev/null | secrets | head -1)
  [[ -n "$hit" ]] && reply deny "'$hit' is staged and looks like a secrets file. Run git restore --staged on it first."
  # A branch created earlier in the same command means the commit lands on it.
  [[ -n "$new_branch" ]] && exit 0
  branch=$(git -C "$dir" branch --show-current 2>/dev/null)
  case "$branch" in
    main|master|develop)
      reply deny "On '$branch' in $dir. Cut a ticket-key branch (git checkout -b ZEN-1234) before committing." ;;
  esac
fi
exit 0
