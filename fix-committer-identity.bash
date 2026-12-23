#!/usr/bin/env bash
set -euo pipefail

DEFAULT_NAME="Bob Doe"
DEFAULT_EMAIL="bob@example.net"
DEFAULT_OLD_COMMITTER_EMAIL="bob@blueberry"

# Show the value that will be used for a variable and where it comes from
show_value() {
  local label="$1" value="$2" default="$3"
  if [ -n "$value" ]; then
    echo "  $label=$value (from environment)"
  else
    echo "  $label=$default (default)"
  fi
}

if [ -z "${NEW_NAME:-}" ] || [ -z "${NEW_EMAIL:-}" ] || [ -z "${OLD_COMMITTER_EMAIL:-}" ]; then
  echo "Warning: one or more variables are not set in the environment." >&2
  echo "The following values would be used:" >&2
  show_value "NEW_NAME" "${NEW_NAME:-}" "$DEFAULT_NAME" >&2
  show_value "NEW_EMAIL" "${NEW_EMAIL:-}" "$DEFAULT_EMAIL" >&2
  show_value "OLD_COMMITTER_EMAIL" "${OLD_COMMITTER_EMAIL:-}" "$DEFAULT_OLD_COMMITTER_EMAIL" >&2

  read -r -p "Continue using defaults for the unset variables? [y/N] " answer
  case "$answer" in
    y|Y) ;;
    *) echo "Aborted." >&2; exit 1 ;;
  esac
fi

# Use the environment value if set, otherwise the default
NEW_NAME="${NEW_NAME:-$DEFAULT_NAME}"
NEW_EMAIL="${NEW_EMAIL:-$DEFAULT_EMAIL}"
OLD_COMMITTER_EMAIL="${OLD_COMMITTER_EMAIL:-$DEFAULT_OLD_COMMITTER_EMAIL}"
export NEW_NAME NEW_EMAIL OLD_COMMITTER_EMAIL

# Refuse to run with uncommitted changes
if [ -n "$(git status --porcelain)" ]; then
  echo "Working tree is not clean. Commit or stash your changes first." >&2
  exit 1
fi

# Safety net: a branch pointing at the original history
git branch -f backup-before-committer-rewrite HEAD

# Rewrite committer only when:
#   - the author email is NOT NEW_EMAIL, AND
#   - the current committer email IS OLD_COMMITTER_EMAIL
# filter-branch preserves GIT_AUTHOR_DATE and GIT_COMMITTER_DATE by default.
git filter-branch -f --env-filter '
if [ "$GIT_AUTHOR_EMAIL" != "$NEW_EMAIL" ] && [ "$GIT_COMMITTER_EMAIL" = "$OLD_COMMITTER_EMAIL" ]; then
  export GIT_COMMITTER_NAME="$NEW_NAME"
  export GIT_COMMITTER_EMAIL="$NEW_EMAIL"
fi
' -- HEAD

# Remove the refs/original backup that filter-branch creates
git for-each-ref --format='%(refname)' refs/original/ | while read -r ref; do
  git update-ref -d "$ref"
done

echo "Done. Verify with: git log --format='%h | author: %an <%ae> | %ad | committer: %cn <%ce> | %cd'"
