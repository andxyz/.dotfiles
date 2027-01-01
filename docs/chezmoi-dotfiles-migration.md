# Move dotfiles to chezmoi, one group at a time

This doc is the plan of the migration. It is at `docs/chezmoi-dotfiles-migration.md` on the `main` branch of the dotfiles repo.
The list of groups and their state is in `docs/migration-group-checklist.md`.
The two docs are the first commit on `main`. Each task updates them in its commit.
`master` does not get the docs: the old installer links each top-level directory, so a `docs` directory there becomes `~/.docs` on the old machines.

The docs do not list machines, the email or the tailnet name, because the repo can be public. The `groups` list on each machine is the record for that machine.

## Context

The old dotfiles repo is at `~/code/personal/andxyz-dotfiles` (GitHub `andxyz/.dotfiles`, branch `master`, 813 commits).
It uses a Ruby symlink installer (`dot_installer.rb`), and its last commit is from 2026-03-25.
Many other machines still use this old system, and they must keep working.

The goal is one chezmoi setup for macOS and Linux that keeps PII and secrets out of the repo as plain text.
chezmoi takes over one file or one config directory at a time, and only on a machine that opts in.
The work is split into 25 tasks. Each task is one commit that a person can review.

We do not use a bare repo with `--work-tree=$HOME`.
chezmoi keeps a source directory with its own file names (`dot_gitconfig.tmpl`) and writes the real files to `$HOME`.
A bare repo on `$HOME` tracks the rendered files, so it would commit the email and secrets that chezmoi fills in.

## Repo layout

- The chezmoi source directory is `~/code/personal/andxyz-dotfiles`, a normal clone. The chezmoi config sets `sourceDir` to it.
- The chezmoi files go on a new orphan branch `main`.
- `master` stays the default branch on GitHub, because the old machines clone and pull it. Only T25 changes it.
- A `.chezmoiroot` file with the content `home` puts the source state in `home/`. All other files at the repo root are outside the source state.

```text
andxyz-dotfiles/                       branch main
├── .chezmoiroot                       content: home
├── README.md
├── mise.toml                          tasks: check, test-linux
├── bin/                               check and test scripts, unlink-target.sh
├── docs/
│   ├── chezmoi-dotfiles-migration.md
│   └── migration-group-checklist.md
└── home/
    ├── .chezmoi.toml.tmpl
    ├── .chezmoiignore
    └── private_dot_config/private_fish/...
```

## Rollout rules

A group is one file or one config directory that moves to chezmoi as a unit, for example `fish`.

1. Each machine opts in to each group. The list `groups` in `~/.config/chezmoi/chezmoi.toml` on the machine names its groups. chezmoi ignores each target that is not in a group on that list.
2. A machine takes one group at a time: add one name to `groups`, check the result, then take the next.
3. A new machine starts with `groups = []`, so chezmoi manages nothing there until you add a name.
4. The old system keeps each path that is not in a group on the machine.
5. The old clone on a machine stays on `master`. Its work tree holds the files that the symlinks point to, so a switch to `main` there breaks them. chezmoi uses a second clone.
6. A file stays on `master` until no machine links to it.

`home/.chezmoi.toml.tmpl` keeps the list when `chezmoi init` writes the config again:

```toml
{{- $groups := list -}}
{{- if hasKey . "groups" -}}
{{-   $groups = .groups -}}
{{- end -}}

sourceDir = {{ .chezmoi.workingTree | quote }}

[data]
    groups = {{ $groups | toJson }}
```

`home/.chezmoiignore` ignores each target, then lets the targets of an enabled group through:

```text
**
{{ if has "fish" .groups }}
!.config
!.config/fish
!.config/fish/config.fish
!.config/fish/functions
!.config/fish/functions/spotify-art.fish
{{ end }}
```

The chezmoi docs say that `!` lines take priority over all other lines.
So a group without a block changes nothing, and a machine without the group name changes nothing.
A `chezmoi add` of a file that has no `!` line gives a warning.

## Incremental plan: tasks T1 to T25

Rules for each task:

1. A task is one commit on `main`. An agent on the first Mac can do it with this doc alone.
2. Each group has its own block in `.chezmoiignore`, also when one commit carries more than one group.
3. A group from the Mac is a copy of the files in `$HOME`. The Mac then gets the group name in its `groups` list, and `chezmoi diff` is empty for the targets of the task. So no task changes a dotfile on the Mac.
4. A group from `master` is a byte copy of the files on `master`. The Mac does not enable it. To build it, put the `master` files in a scratch destination and run `chezmoi add` there, so chezmoi sets the names and modes. To check it, run `chezmoi apply` into a second scratch destination and compare the result with `master`.
5. The commit ticks its task here and the boxes of its groups in the checklist.
6. From T4 on, `mise run check` passes before the commit.
7. No task pushes. The owner decides when to push `main`, because a push publishes to GitHub.
8. Docs and commit messages follow the writing rules of the owner (`ste80-humanizer`, backticks, the "why" in the commit body).

### Foundation

- [x] **T1: Add the migration plan and the group checklist.**
  Check that no symlink in `$HOME` points into the clone. Run `git switch --orphan main`. Write the two docs and commit them.
  Done when `main` has only the two files in `docs/`, and `git rev-parse master` gives the same commit as before.
- [x] **T2: Add the chezmoi scaffold with the group gate.**
  Run `brew install chezmoi`. Write `.chezmoiroot`, `home/.chezmoi.toml.tmpl`, `home/.chezmoiignore` with only the `**` line, and a short `README.md` that points to this doc. Run `chezmoi init --source ~/code/personal/andxyz-dotfiles` and `chmod 600` on the config.
  Done when `chezmoi doctor` shows no errors and `chezmoi managed` prints nothing. It also prints nothing with a test entry in `home/`, which shows that the `**` line ignores each target. `chezmoi execute-template '{{ .chezmoi.sourceDir }} {{ .chezmoi.workingTree }}'` prints the `home` path, then the repo root. If it does not, set `sourceDir` to `{{ .chezmoi.homeDir }}/code/personal/andxyz-dotfiles`.
- [x] **T3: Add the `fish` group.**
  Record `shasum` of the two files. Add the `fish` block to `.chezmoiignore`, set `groups = ["fish"]`, and run `chezmoi add ~/.config/fish/config.fish ~/.config/fish/functions/spotify-art.fish`. The files are plain copies.
  chezmoi does not manage the other fish files, because another program writes each one: `fish_variables` (fish), `conf.d/omf.fish` (oh-my-fish), `conf.d/rustup.fish` (rustup), `conf.d/docker.fish` (a setup script of a work project), `functions/wt.fish` and the files in `completions/` (CLIs).
  Done when `chezmoi managed` lists only `.config`, `.config/fish`, `config.fish`, `functions` and `spotify-art.fish`. `chezmoi diff` is empty and `chezmoi verify` exits with 0. With `groups = []`, `chezmoi managed` and `chezmoi apply --dry-run --verbose` print nothing. A config copy without the `groups` line makes `chezmoi --config <copy> diff` stop with a template error. The `shasum` values are the same, and `fish -i -c 'echo ok'` prints `ok` with no error lines.
- [x] **T4: Add `mise run check`.**
  Write `mise.toml` and `bin/check.sh`. `mise.toml` sets the `shellcheck` version. The check runs `chezmoi doctor`. It makes each scratch config with `chezmoi init`, so it also renders `home/.chezmoi.toml.tmpl`. It confirms that an empty `groups` list manages nothing. It reads the group names from `home/.chezmoiignore`, turns all of them on, and runs `chezmoi apply --exclude=encrypted` and `chezmoi verify` with a scratch destination. It searches the files in the index and in the work tree for the email, the tailnet name and the home path, with values that it reads from the local chezmoi config and `git config`. It runs `shellcheck` on `bin/`.
  Done when the check passes on a clean tree, and fails when a staged test file has the home path.
- [x] **T5: Add `bin/unlink-target.sh` for machines on the old system.**
  The script prepares a target on a machine that uses the old system: it makes a backup, unfolds each linked parent directory, and puts a real copy in place of a linked target. `bin/test-unlink-target.sh` builds a scratch `HOME` with a fake old clone and checks that the content is the same and that no link is left on the path. "A group on another machine" calls the script.
  Done when the test passes on macOS and `shellcheck` is clean.
- [ ] **T6: Add the Linux container test.**
  Write `bin/test-linux.sh` and the mise task `test-linux`. The test starts an `archlinux` container with the repo mounted read-only. It installs chezmoi and fish, runs `chezmoi init` with test values for the prompts, turns all groups on and runs `chezmoi apply --exclude=encrypted`. It also runs `bin/test-unlink-target.sh` in the container. This task needs colima in the running state.
  Done when the test passes. The commit body lists each error that fish prints in the container.
- [ ] **T7: Make `config.fish` a template for Linux.**
  Put the Homebrew lines, `CAROOT` and the `htop` alias inside `{{ if eq .chezmoi.os "darwin" }}`.
  Done when `chezmoi diff` is empty on the Mac, and fish in the container prints no error from a macOS line. The commit body lists the errors that stay, for example a tool that the container does not have.

### Groups from the Mac

- [ ] **T8: Add the `oh-my-posh` and `omf` groups.** `config.omp.json` stays a plain file: it has its own `{{ }}` text.
- [ ] **T9: Add the `ghostty` and `alacritty` groups.**
- [ ] **T10: Add the `zed` group.** `settings.json`, `keymap.json` and `tasks.json`. `prompts/` stays out.
- [ ] **T11: Add the `mise`, `television`, `pgcli`, `gh` and `worktrunk` groups.** `gh/hosts.yml`, `worktrunk/approvals.toml`, `pgcli/history` and `pgcli/log` stay out. `worktrunk/config.toml` stays a plain file for the `{{ }}` reason.
- [ ] **T12: Add the `sketchybar` group for macOS only.** Its block is the first one with `eq .chezmoi.os "darwin"`. Done when the Linux test shows no `~/.config/sketchybar` with the group on.
- [ ] **T13: Add the `git` group with prompts for name and email.** See "PII". `~/.gitconfig` is a template. `~/.gitignore_global` and `~/.gitmessage` are plain. Done when `git config --get user.email` gives the same value as before, and the Linux test shows the test email and no `subl` editor line.
- [ ] **T14: Add the `ssh` group with prompts for the key name and the tailnet.** See "PII". Done when `ssh -G github.com` prints the same text as before, and the Linux test shows no colima include line.
- [ ] **T15: Add age encryption and the `claude` group.** See "Secrets". Make the key, add the age settings to the config template, and add `~/.claude/settings.json` with `chezmoi add --encrypt`. Done when the file in the repo starts with `-----BEGIN AGE ENCRYPTED FILE-----`, and a config whose `identity` file is missing skips the group. The owner then makes the second copy of the key.
- [ ] **T16: Add the `agents` group.** `~/.agents/AGENTS.md`, `~/.agents/.claude/how-we-work/`, `~/.agents/.claude/settings.json` and `~/.claude/CLAUDE.md`. Before this task the owner chooses plain or encrypted, because these docs describe how the owner works.
- [ ] **T17: Add the `private` group.** Each private file is an empty `create_private_` file: `~/.gitconfig-private`, `~/.mailmap-private`, `~/.shell/path_envs_private`, `~/.shell/config_interactive_private` and `~/.bash/bash_functions_private`. chezmoi makes a missing file with mode `600` and does not change a file that exists. Add a short section to this doc on how to make one of them an encrypted file.

### Groups from `master`

- [ ] **T18: Add the `shell` group.** `~/.shell/`. The commit body lists each line that names the path of the old clone.
- [ ] **T19: Add the `zsh` group.** `~/.zshrc`, `~/.zshenv`, `~/.zprofile` and `~/.zsh/`.
- [ ] **T20: Add the `bash` group.** `~/.bashrc`, `~/.bash_profile`, `~/.profile` and `~/.bash/`.
- [ ] **T21: Add the `starship`, `spaceship`, `tmux`, `zellij` and `readline` groups.**
- [ ] **T22: Add the `ruby`, `psql`, `elixir` and `js` groups.**
- [ ] **T23: Add the `search`, `debuggers`, `ctags`, `mailcap`, `hg`, `git-template` and `hammerspoon` groups.** `hammerspoon` is for macOS only.

### End of the old system

- [ ] **T24: Carry the setup scripts and the notes over from `master`.** The scripts go to `scripts/` as byte copies: `brew_*.sh`, `Brewfile.*`, `languages/`, `osx_app_preferences.sh`, `xcode_install_stuff.sh` and `bin/osx_tweaks.sh`. chezmoi does not run them. The notes go to `docs/notes/` with hyphen names.
- [ ] **T25: Add a notice to `README.md` on `master`.** The notice says that `master` is the archive of the symlink setup and that `main` has the chezmoi setup. This is the only commit on `master`. The old installer does not link `README.md`. The old machines pull `master`, so the owner says when to do this task.

## Groups

`docs/migration-group-checklist.md` lists each group, with one box for each.
The list comes from the files on `master` and from the config directories that are new on the Mac.

## A group on another machine

The owner does these steps on each machine. The fish group is the example.

```shell
brew install chezmoi          # macOS
sudo pacman -S chezmoi        # Arch
sh -c "$(curl -fsLS https://get.chezmoi.io/lb)"   # other Linux, installs to ~/.local/bin

chezmoi init --source ~/code/personal/andxyz-dotfiles --ssh --branch main andxyz/.dotfiles
chezmoi managed               # prints nothing, because groups is empty
```

If the old clone is at that path on the machine, give another `--source` path. The `sourceDir` line in the config follows the clone.

Do this step before the group name goes into `groups`:

1. Prepare the target with `bin/unlink-target.sh` in the chezmoi clone. Run it with `--dry-run` first, which prints the changes and makes none.

   ```shell
   cd ~/code/personal/andxyz-dotfiles
   bin/unlink-target.sh --dry-run ~/.config/fish
   bin/unlink-target.sh ~/.config/fish
   ```

   The script does three things:

   - It makes a backup, `~/config-fish-before-chezmoi-<time>.tgz`. The backup has the content that the links point to.
   - It unfolds each linked parent directory. The old installer links the whole `config` directory as `~/.config`. The new `~/.config` is a real directory with one link for each entry of the old one, so each app still finds its files.
   - It replaces a linked target with a real copy.

After this step the machine reads the same content as before. Then:

2. Add `fish` to `groups` with `chezmoi edit-config`, and run `chezmoi diff`. The old fish config uses fisher and starship, and the new one uses oh-my-fish and oh-my-posh, so the diff is large. A group from `master` gives no content diff.
3. For each file, choose one: take the new text, keep local lines with `chezmoi merge <file>`, or put a condition for this OS in the source template and commit it.
4. Run `chezmoi apply ~/.config/fish`, then start a new fish shell.
5. To go back, remove `fish` from `groups`. Then restore the backup, or make the old link again. The script prints the old target of each link that it unfolds.

Notes:

- chezmoi 2.75.1 replaces a linked directory with a new real directory that has only the managed files. In a test with a linked `.config` and the `fish` group, `chezmoi apply` left only `fish` in `.config`. The old clone kept its files, but the other apps then find no config in `~/.config`. The script unfolds the link first, so the other entries stay.
- Run the script also for a target that does not exist yet, for example `~/.config/ghostty` on a machine with a linked `~/.config`. chezmoi replaces the linked parent in that case too.
- If a real target has a linked directory in it, the script names that directory. Run the script on it too.
- A linked file such as `~/.gitconfig` does not need the script. The chezmoi migration page says that `chezmoi apply` replaces the link with the file contents. The script still works on such a file, and it makes the backup.
- Do not run `dot_installer.rb` again on a machine that has a group. It asks to replace the real files with links.

## PII: prompts at `chezmoi init`

T13 adds the first prompts. Each prompt goes into `.chezmoi.toml.tmpl` in the task of the group that needs it.
The same task gives the scratch config in `bin/check.sh` a test value for the prompt, because the check runs `chezmoi init` with no terminal.

```toml
{{- $email := promptStringOnce . "email" "Git email address" -}}
[data]
    email = {{ $email | quote }}
```

- chezmoi stores the answer in `~/.config/chezmoi/chezmoi.toml`, which is local to the machine. A later `chezmoi init` asks only the new questions.
- `git` needs `name` and `email`. `ssh` needs `sshKey` (the key file name) and `tailnet`.
- `~/.gitconfig`: `[user]` uses `{{ .name }}` and `{{ .email }}`. `core.editor = subl -w` and the delta `subl://` link format are inside `{{ if eq .chezmoi.os "darwin" }}`. On Linux git then uses `$EDITOR`.
- `~/.ssh/config`: `Include {{ .chezmoi.homeDir }}/.colima/ssh_config` on macOS only, `IdentityFile ~/.ssh/{{ .sshKey }}`, and the tailnet host blocks only if `.tailnet` has a value.
- Privacy: each commit still shows the author email on GitHub, and `master` already publishes it in `gitconfig`. Give the GitHub noreply address at the prompt to hide it.

## Secrets: age-encrypted files

T15 sets this up. A scan of the first Mac found no secret with a value in the candidate files.
`~/.gitconfig-private` and `~/.mailmap-private` are empty there, and `gh` keeps its token in the Keychain.

- Make the key one time: `chezmoi age-keygen --output ~/.config/chezmoi/key.txt`. chezmoi has built-in age, so the `age` binary is not necessary.
- The private key is never in the repo. The owner carries it by hand to `~/.config/chezmoi/key.txt` on each machine, with mode `600`. Keep one more copy outside the machines, for example in a password manager.
- `.chezmoi.toml.tmpl` gets `encryption = "age"` at the top and an `[age]` section with `identity` and `recipient`. The recipient is the public key, so it can be in the repo.
- `chezmoi add --encrypt <file>` adds an encrypted file. `chezmoi edit <file>` decrypts it for the editor and encrypts it again.
- A group with encrypted files opens only if the key file is there. Its condition in `.chezmoiignore` is `and (has "claude" .groups) (stat (joinPath .chezmoi.homeDir ".config/chezmoi/key.txt"))`. So a machine without the key skips those files.
- Privacy: the ciphertext is public if the repo is public.

## Daily use

- Edit a file: `chezmoi edit --apply <file>`. Or edit the source file in the repo, then run `chezmoi apply`.
- After an app changes a plain or encrypted file: `chezmoi re-add`. It skips templates, so use `chezmoi merge <file>` for a template.
- Get changes from another machine: `chezmoi update`. It changes only the groups of that machine.
- Commit and push with git in the repo. `chezmoi cd` opens a shell there.
- A change that the old machines also need goes to `master` too, until the file leaves `master`.

## Verification

- Each task has a "Done when" line, or uses rule 3 or rule 4 of the task rules.
- `mise run check` (T4) runs before each commit. `mise run test-linux` (T6) runs before each commit that adds a template or an OS condition.
- `bin/test-unlink-target.sh` (T5) proves the steps for a machine on the old system before the owner uses them on a real one.

## Sources

- https://www.chezmoi.io/reference/concepts/ and https://www.chezmoi.io/reference/configuration-file/variables/ (`sourceDir`, `workingTree`)
- https://www.chezmoi.io/reference/special-files/chezmoiroot/ and https://www.chezmoi.io/comparison-table/
- https://www.chezmoi.io/reference/special-files/chezmoiignore/ (`!` lines, templates) and https://www.chezmoi.io/reference/templates/functions/stat/
- https://www.chezmoi.io/migrating-from-another-dotfile-manager/ (links become files) and https://www.chezmoi.io/reference/commands/apply/
- https://www.chezmoi.io/reference/target-types/ (`create_`) and https://www.chezmoi.io/reference/commands/add/
- https://www.chezmoi.io/user-guide/setup/ and https://www.chezmoi.io/reference/commands/init/ (`promptStringOnce`, `--branch`, `--ssh`)
- https://www.chezmoi.io/user-guide/encryption/age/ and https://www.chezmoi.io/install/
