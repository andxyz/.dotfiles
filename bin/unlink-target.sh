#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
usage: unlink-target.sh [--dry-run] <target>...

Prepare a target of the old symlink setup before chezmoi manages it.
A target is a file or a directory in $HOME, for example ~/.config/fish.

For each target the script:
  1. makes a backup in $HOME, with the content that the links point to
  2. changes each linked parent directory into a real directory of links
  3. changes a linked target into a real copy

--dry-run prints the changes and makes none.
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

say() {
  printf '%s\n' "$*"
}

run() {
  if [ "$dry_run" -eq 1 ]; then
    printf 'would run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

mode_of() {
  stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"
}

is_link() {
  [ -L "$1" ] || { [ "$2" -eq 1 ] && [ -e "$1" ]; }
}

new_path() {
  local new="$1.unlink-new"
  if [ -e "$new" ] || [ -L "$new" ]; then
    die "$new exists. Remove it, then run the script again."
  fi
  if [ "$dry_run" -eq 0 ] && [ ! -L "$1" ]; then
    die "$1 is not a link"
  fi
  printf '%s\n' "$new"
}

relative_path() {
  local target=${1%/}
  case $target in
    "$home"/*) target=${target#"$home"/} ;;
    /*) die "$1 is not in $home" ;;
  esac
  case "/$target/" in
    */../* | */./* | *//*) die "$1 is not a plain path in $home" ;;
  esac
  printf '%s\n' "$target"
}

backup() {
  local rel=$1 name file n=1
  name=${rel//\//-}
  name="$home/${name#.}-before-chezmoi-$stamp"
  file="$name.tgz"
  while [ -e "$file" ]; do
    file="$name-$n.tgz"
    n=$((n + 1))
  done
  say "backup: $file"
  (umask 077 && run tar -czhf "$file" -C "$home" "$rel")
}

unfold() {
  local link=$1 new old entry
  new=$(new_path "$link")
  old=$(cd -P "$link" && pwd -P)
  say "unfold: $link was a link to $old"
  run mkdir -m "$(mode_of "$old")" "$new"
  for entry in "$old"/* "$old"/.[!.]* "$old"/..?*; do
    if [ -e "$entry" ] || [ -L "$entry" ]; then
      run ln -s "$entry" "$new/"
    fi
  done
  run rm "$link"
  run mv "$new" "$link"
}

copy_real() {
  local link=$1 new
  new=$(new_path "$link")
  say "copy: $link becomes a real copy"
  if ! run cp -RLp "$link" "$new" || ! run diff -rq "$link" "$new"; then
    run rm -rf "$new"
    die "the copy of $link is not complete. The link is not changed."
  fi
  run rm "$link"
  run mv "$new" "$link"
}

note_linked_directories() {
  local link
  find "$1" -type l | while IFS= read -r link; do
    if [ -d "$link" ]; then
      say "note: $link is a linked directory. Run the script on it before chezmoi manages a file in it."
    fi
  done || true
}

prepare() {
  local rel=$1 path=$home rest=$1 part unfolded=0

  say "target: $home/$rel"
  if [ -L "$home/$rel" ] && [ ! -e "$home/$rel" ]; then
    die "$home/$rel is a broken link"
  fi
  if [ -e "$home/$rel" ]; then
    backup "$rel"
  fi

  while [ "$rest" != "${rest#*/}" ]; do
    part=${rest%%/*}
    rest=${rest#*/}
    path="$path/$part"
    if is_link "$path" "$unfolded"; then
      [ -d "$path" ] || die "$path is a link, and it does not point to a directory"
      unfold "$path"
      unfolded=1
    elif [ ! -e "$path" ]; then
      say "done: $path does not exist, so chezmoi makes it"
      return 0
    elif [ ! -d "$path" ]; then
      die "$path is not a directory"
    else
      unfolded=0
    fi
  done

  path="$path/$rest"
  if is_link "$path" "$unfolded"; then
    copy_real "$path"
  elif [ -d "$path" ]; then
    note_linked_directories "$path"
  fi
  say "done: $path"
}

dry_run=0
targets=()
while [ $# -gt 0 ]; do
  case $1 in
    -n | --dry-run) dry_run=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*)
      usage >&2
      exit 2
      ;;
    *) targets+=("$1") ;;
  esac
  shift
done
if [ ${#targets[@]} -eq 0 ]; then
  usage >&2
  exit 2
fi

home=${HOME%/}
[ -d "$home" ] || die "HOME is not a directory"
for tool in tar diff; do
  command -v "$tool" >/dev/null || die "$tool is not installed"
done
stamp=$(date +%Y%m%d-%H%M%S)

for target in "${targets[@]}"; do
  rel=$(relative_path "$target")
  [ -n "$rel" ] || die "$target is not a path in $home"
  prepare "$rel"
done
if [ "$dry_run" -eq 1 ]; then
  say 'dry run: no change made'
fi
