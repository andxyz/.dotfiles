# andxyz dotfiles

chezmoi manages these dotfiles on macOS and Linux. A machine takes one group of files at a time.

- `docs/chezmoi-dotfiles-migration.md` has the rollout rules and the tasks.
- `docs/migration-group-checklist.md` lists the groups and their state.

The branch `master` has the old symlink setup. Machines that still use it stay on `master`.

## Start on a machine

```shell
chezmoi init --source ~/code/personal/andxyz-dotfiles --ssh --branch main andxyz/.dotfiles
chezmoi managed
```

`chezmoi managed` prints nothing at first, because the `groups` list in `~/.config/chezmoi/chezmoi.toml` is empty.
Read "A group on another machine" in the migration doc before you add a group name to the list.

## Check a change

```shell
mise run check
```

Run the check before each commit. It uses scratch directories, so it does not change a file in `$HOME`.
