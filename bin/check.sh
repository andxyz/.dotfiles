#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-check.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
failed=0
searched=''

result() {
  if [ "$1" -eq 0 ]; then
    printf 'ok    %s\n' "$2"
  else
    printf 'FAIL  %s\n' "$2"
    failed=1
  fi
}

scratch_chezmoi() {
  local name=$1
  shift
  chezmoi --config "$scratch/$name/chezmoi.toml" --source "$repo" --destination "$scratch/$name/dest" --no-tty "$@"
}

init_scratch() {
  local name=$1 groups=$2
  mkdir -p "$scratch/$name/dest"
  printf '[data]\n    groups = %s\n' "$groups" >"$scratch/$name/chezmoi.toml"
  scratch_chezmoi "$name" init --config-path "$scratch/$name/chezmoi.toml"
}

check_doctor() {
  local out
  out=$(chezmoi doctor --no-network 2>&1) && return 0
  printf '%s\n' "$out"
  return 1
}

check_empty_gate() {
  local managed
  init_scratch empty '[]' || return 1
  managed=$(scratch_chezmoi empty managed) || return 1
  [ -z "$managed" ] && return 0
  printf 'chezmoi manages these targets with groups = []:\n%s\n' "$managed"
  return 1
}

group_list() {
  local names
  names=$(grep -o 'has "[^"]*" \.groups' "$repo/home/.chezmoiignore" | cut -d'"' -f2 | sort -u) || true
  [ -n "$names" ] || return 0
  printf '%s\n' "$names" | sed 's/.*/"&"/' | paste -sd, -
}

check_all_groups() {
  local groups managed
  groups=$(group_list) || return 1
  if [ -z "$groups" ]; then
    printf 'home/.chezmoiignore has no group\n'
    return 1
  fi
  init_scratch all "[$groups]" || return 1
  scratch_chezmoi all apply --exclude=encrypted || return 1
  scratch_chezmoi all verify --exclude=encrypted || return 1
  managed=$(scratch_chezmoi all managed) || return 1
  [ -n "$managed" ] && return 0
  printf 'chezmoi manages no target with groups = [%s]\n' "$groups"
  return 1
}

chezmoi_data() {
  chezmoi execute-template "{{ if hasKey . \"$1\" }}{{ index . \"$1\" }}{{ end }}"
}

grep_repo() {
  local rc=0
  git -C "$repo" grep -n -I -i -F "$@" || rc=$?
  [ "$rc" -le 1 ]
}

search_repo() {
  local label=$1 value=$2 found
  [ -n "$value" ] || return 0
  searched="$searched${searched:+, }$label"
  found=$(grep_repo --cached -e "$value" && grep_repo --untracked -e "$value") || return 1
  [ -n "$found" ] || return 0
  printf 'found %s in:\n%s\n' "$label" "$(printf '%s\n' "$found" | sort -u)"
  return 1
}

check_pii() {
  local rc=0 git_email data_email tailnet
  git_email=$(git -C "$repo" config user.email || true)
  data_email=$(chezmoi_data email) || return 1
  tailnet=$(chezmoi_data tailnet) || return 1
  search_repo 'the home path' "$HOME" || rc=1
  search_repo 'the git email' "$git_email" || rc=1
  search_repo 'the chezmoi email' "$data_email" || rc=1
  search_repo 'the tailnet name' "$tailnet" || rc=1
  return "$rc"
}

check_shellcheck() {
  if ! command -v shellcheck >/dev/null; then
    printf 'shellcheck is not installed\n'
    return 1
  fi
  shellcheck "$repo"/bin/*.sh
}

set +e
check_doctor
result $? 'chezmoi doctor has no error'
check_empty_gate
result $? 'an empty groups list manages nothing'
check_all_groups
result $? 'all groups apply to a scratch destination'
check_pii
result $? 'the files have no PII'
printf '      searched for: %s\n' "${searched:-nothing}"
check_shellcheck
result $? 'shellcheck on bin/'

exit "$failed"
