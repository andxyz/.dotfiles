#!/usr/bin/env bash
set -euo pipefail

script=$(cd "$(dirname "$0")" && pwd -P)/unlink-target.sh
scratch=$(mktemp -d "${TMPDIR:-/tmp}/unlink-target-test.XXXXXX")
scratch=$(cd "$scratch" && pwd -P)
trap 'rm -rf "$scratch"' EXIT
out="$scratch/out.txt"
failed=0

expect() {
  local name=$1
  shift
  if "$@" >/dev/null 2>&1; then
    printf 'ok    %s\n' "$name"
  else
    printf 'FAIL  %s\n' "$name"
    failed=1
  fi
}

expect_not() {
  local name=$1
  shift
  if "$@" >/dev/null 2>&1; then
    printf 'FAIL  %s\n' "$name"
    failed=1
  else
    printf 'ok    %s\n' "$name"
  fi
}

fixture() {
  printf '\n%s\n' "$1"
  rm -rf "${scratch:?}/home" "${scratch:?}/expect"
  export HOME="$scratch/home"
  clone="$HOME/code/dotfiles"
  mkdir -p "$clone/config/fish/functions" "$clone/config/ghostty"
  chmod 700 "$clone/config"
  printf 'set -gx EDITOR vi\n' >"$clone/config/fish/config.fish"
  printf 'function a; end\n' >"$clone/config/fish/functions/a.fish"
  printf 'theme = dark\n' >"$clone/config/ghostty/config"
  printf 'hidden\n' >"$clone/config/.hidden"
  printf '[user]\n' >"$clone/gitconfig"
  ln -s "$clone/config" "$HOME/.config"
  ln -s "$clone/gitconfig" "$HOME/.gitconfig"
  cp -RL "$clone/config" "$scratch/expect"
}

backups() {
  find "$HOME" -maxdepth 1 -name '*-before-chezmoi-*.tgz' "$@"
}

same_content() {
  expect 'the content of .config is the same' diff -r "$HOME/.config" "$scratch/expect"
  expect 'the old clone is the same' diff -r "$clone/config" "$scratch/expect"
}

fixture 'a directory below a linked ~/.config'
expect 'the script exits with 0' "$script" "$HOME/.config/fish"
expect '.config is a directory' test -d "$HOME/.config"
expect_not '.config is not a link' test -L "$HOME/.config"
expect '.config has the mode of the old directory' test -n "$(find "$HOME/.config" -maxdepth 0 -perm 700)"
expect '.config/fish is a directory' test -d "$HOME/.config/fish"
expect_not '.config/fish is not a link' test -L "$HOME/.config/fish"
expect 'no link is below .config/fish' test -z "$(find "$HOME/.config/fish" -type l)"
expect '.config/ghostty is a link' test -L "$HOME/.config/ghostty"
expect '.config/.hidden is a link' test -L "$HOME/.config/.hidden"
same_content
expect 'one backup is in HOME, with mode 600' test "$(backups -perm 600 | wc -l)" -eq 1
expect 'the backup has config.fish as a file' test "$(tar -tvzf "$(backups)" | grep -c '^-.*\.config/fish/config\.fish$')" -eq 1
printf 'new line\n' >>"$HOME/.config/fish/config.fish"
expect 'a change in .config/fish does not reach the old clone' diff "$clone/config/fish/config.fish" "$scratch/expect/fish/config.fish"

fixture 'a second run on the same target'
"$script" "$HOME/.config/fish" >"$out" 2>&1
expect 'the script exits with 0' "$script" "$HOME/.config/fish"
expect_not '.config/fish is not a link' test -L "$HOME/.config/fish"
same_content
expect 'each run has its own backup' test "$(backups | wc -l)" -eq 2

fixture 'a linked file'
expect 'the script exits with 0' "$script" "$HOME/.gitconfig"
expect '.gitconfig is a file' test -f "$HOME/.gitconfig"
expect_not '.gitconfig is not a link' test -L "$HOME/.gitconfig"
expect '.gitconfig has the same content' diff "$HOME/.gitconfig" "$clone/gitconfig"
expect 'the backup has .gitconfig as a file' test "$(tar -tvzf "$(backups)" | grep -c '^-.*\.gitconfig$')" -eq 1

fixture 'a dry run'
"$script" --dry-run "$HOME/.config/fish" >"$out" 2>&1 || true
expect 'the output names the unfold' grep -q "^unfold: $HOME/.config " "$out"
expect 'the output names the copy' grep -q "^copy: $HOME/.config/fish " "$out"
expect 'the output says that no change was made' grep -q '^dry run: no change made$' "$out"
expect '.config is a link' test -L "$HOME/.config"
expect 'no backup is in HOME' test -z "$(backups)"
expect 'no work path is left' test -z "$(find "$HOME" -name '*.unlink-new')"

fixture 'a target that does not exist below a linked ~/.config'
expect 'the script exits with 0' "$script" "$HOME/.config/newapp"
expect_not '.config is not a link' test -L "$HOME/.config"
expect_not '.config/newapp does not exist' test -e "$HOME/.config/newapp"
expect 'no backup is in HOME' test -z "$(backups)"
same_content
mkdir "$HOME/.config/newapp"
expect_not 'a new directory in .config does not reach the old clone' test -e "$clone/config/newapp"

fixture 'a file three levels below a linked ~/.config'
expect 'the script exits with 0' "$script" "$HOME/.config/fish/functions/a.fish"
expect_not '.config is not a link' test -L "$HOME/.config"
expect_not '.config/fish is not a link' test -L "$HOME/.config/fish"
expect_not '.config/fish/functions is not a link' test -L "$HOME/.config/fish/functions"
expect 'a.fish is a file' test -f "$HOME/.config/fish/functions/a.fish"
expect_not 'a.fish is not a link' test -L "$HOME/.config/fish/functions/a.fish"
expect '.config/fish/config.fish is a link' test -L "$HOME/.config/fish/config.fish"
same_content

fixture 'a relative link and a relative target'
rm "$HOME/.config"
ln -s code/dotfiles/config "$HOME/.config"
expect 'the script exits with 0' "$script" .config/fish
expect_not '.config is not a link' test -L "$HOME/.config"
expect_not '.config/fish is not a link' test -L "$HOME/.config/fish"
expect '.config/ghostty/config is a file' test -f "$HOME/.config/ghostty/config"
same_content

fixture 'a real directory with a linked directory in it'
mkdir "$HOME/.app"
printf 'x\n' >"$HOME/.app/file"
ln -s "$clone/config/ghostty" "$HOME/.app/sub"
"$script" "$HOME/.app" >"$out" 2>&1 || true
expect 'the output names the linked directory' grep -q "^note: $HOME/.app/sub is a linked directory" "$out"
expect '.app/sub is a link' test -L "$HOME/.app/sub"
expect 'one backup is in HOME' test "$(backups | wc -l)" -eq 1

fixture 'targets that the script refuses'
ln -s "$HOME/nothing" "$HOME/.broken"
mkdir "$HOME/.config.unlink-new"
expect_not 'the script refuses a path that is not in HOME' "$script" /etc/hosts
expect_not 'the script refuses HOME' "$script" "$HOME"
expect_not 'the script refuses a path with ..' "$script" "$HOME/../x"
expect_not 'the script refuses a broken link' "$script" "$HOME/.broken"
expect_not 'the script refuses a target whose work path exists' "$script" "$HOME/.config/fish"
expect_not 'the script refuses a run with no target' "$script"
expect '.config is a link' test -L "$HOME/.config"
expect '.broken is a link' test -L "$HOME/.broken"
same_content

printf '\n'
if [ "$failed" -eq 0 ]; then
  printf 'all checks passed\n'
else
  printf 'some checks failed\n'
fi
exit "$failed"
