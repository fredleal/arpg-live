#!/usr/bin/env bash
# Creates the state labels used by the agent workflow. Run once with an owner's gh login.
# Usage: scripts/labels.sh [owner/repo]   (default: fredleal/arpg-live)
set -euo pipefail

repo="${1:-fredleal/arpg-live}"

create() {
  gh label create "$1" --repo "$repo" --color "$2" --description "$3" --force
}

create "agent:ready"      "0e8a16" "Ready for the agent to pick up"
create "agent:working"    "fbca04" "The agent is working on it"
create "waiting-for-fred" "1d76db" "PR waiting for Fred's review"
create "pre-approved"     "5319e7" "The reviewer agent found no blocking issues"
create "blocked"          "b60205" "The agent could not finish; see the comment"
create "needs-info"       "d93f0b" "The issue is missing information; questions in the comments"

echo "Labels ready on $repo"
