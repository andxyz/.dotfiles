# Migration group checklist

Each box is one group: one file or one config directory that moves to chezmoi as a unit.
Tick a box when the group is in the repo on `main`. The rules and the tasks are in `chezmoi-dotfiles-migration.md`.

The date is the last change on `master`. An old date can mean that the file is stable or that nothing uses it. Decide that before the task.

## Shell

- [ ] `fish`: `~/.config/fish/` (2026-03). T3 takes the new config of the Mac, not the one on `master`
- [ ] `shell`: `~/.shell/` (2025-10, 199 commits). bash and zsh both load it. T18
- [ ] `zsh`: `~/.zshrc`, `~/.zshenv`, `~/.zprofile`, `~/.zsh/` (2025-07). T19
- [ ] `bash`: `~/.bashrc`, `~/.bash_profile`, `~/.profile`, `~/.bash/` (2025-06). T20
- [ ] `starship`: `~/.config/starship.toml` (2026-03). T21
- [ ] `spaceship`: `~/.config/spaceship.zsh` (2024-05). T21
- [ ] `readline`: `~/.inputrc`, `~/.editrc` (2018-02). T21
- [ ] `tmux`: `~/.tmux.conf` (2020-05). T21
- [ ] `zellij`: `~/.config/zellij/config.kdl` (2025-10). T21

## Git

- [ ] `git`: `~/.gitconfig`, `~/.gitignore_global`, `~/.gitmessage` (2025-07, 144 commits). `.gitconfig` is a template. T13
- [ ] `git-template`: `~/.git-template/` (2025-07). `init.templatedir` is commented out, so check that a machine still uses it. T23
- [ ] `hg`: `~/.hgignore` (2017-10). T23

## Terminals and editors

- [ ] `ghostty`: `~/.config/ghostty/config` (2025-09). T9
- [ ] `zed`: `settings.json`, `keymap.json`, `tasks.json` in `~/.config/zed/` (2026-03). T10
- [ ] `mise`: `~/.config/mise/config.toml` (2026-03). T11

## Languages and tools

- [ ] `ruby`: `~/.irbrc`, `~/.pryrc`, `~/.gemrc` (2026-03). Check if `pryrc` loads `enable_db_debug_logger.rb`, which the old installer does not link. T22
- [ ] `psql`: `~/.psqlrc` (2019-11). T22
- [ ] `elixir`: `~/.iex.exs` (2017-01). T22
- [ ] `js`: `~/.jshintrc`, `~/.prettier.config.js` (2019-09). T22
- [ ] `search`: `~/.ripgreprc`, `~/.ackrc`, `~/.agignore` (2020-02). T23
- [ ] `debuggers`: `~/.gdbinit`, `~/.config/dlv/config.yml` (2025-07). T23
- [ ] `ctags`: `~/.ctags` (2018-09). The old installer does not link it. T23
- [ ] `mailcap`: `~/.mailcap` (2014-09). T23

## macOS

- [ ] `hammerspoon`: `~/.hammerspoon/init.lua` (2018-12). T23

## Private files

These files are not on `master`. `.gitignore` excludes `*_private`, so they are only on the machines.
T17 makes each one an empty local file. After that, the owner can make one an age-encrypted file.

- [ ] `~/.gitconfig-private`, `~/.mailmap-private`
- [ ] `~/.shell/path_envs_private`, `~/.shell/config_interactive_private`
- [ ] `~/.bash/bash_functions_private`
- [ ] `~/.profile_*_private`. The name has a company name, so T17 leaves it out. Each machine keeps its own file

## Machine setup scripts and notes

The old installer does not link these files. T24 carries them over as they are.
After that, a script can become a chezmoi `run_onchange_` script.

- [ ] Homebrew: `brew_*.sh`, `Brewfile.*.hide` (2026-03)
- [ ] Language installers: `languages/*.sh` (2026-03, 142 commits). mise now installs most of these tools
- [ ] macOS settings: `osx_app_preferences.sh`, `bin/osx_tweaks.sh`, `xcode_install_stuff.sh` (2025-07)
- [ ] Notes: `cheatsheets.md`, `fonts.md`, `README-sublimetext.md`, `omarchy/virtual-audio.md` and the `*.hide` files

## New since `master`

These groups are in `$HOME` on the Mac and not on `master`.

- [ ] `oh-my-posh`: `~/.config/oh-my-posh/config.omp.json`. Plain, never a template: it has its own `{{ }}` text. `config.fish` calls it. T8
- [ ] `omf`: `~/.config/omf/`. T8
- [ ] `alacritty`: `~/.config/alacritty/alacritty.toml`. The branch `charon-wsl` has a Windows copy in `sys_windows/`. T9
- [ ] `television`: `~/.config/television/config.toml`. T11
- [ ] `pgcli`: `~/.config/pgcli/config`. T11
- [ ] `gh`: `~/.config/gh/config.yml`. `hosts.yml` holds login state and stays out. T11
- [ ] `worktrunk`: `config.toml`, `intellij-close-check.sh` in `~/.config/worktrunk/`. Plain, never a template. `approvals.toml` stays out. T11
- [ ] `sketchybar`: `~/.config/sketchybar/`. macOS only. T12
- [ ] `ssh`: `~/.ssh/config`. A template. Keys and `known_hosts` stay out: each machine has its own key. T14
- [ ] `claude`: `~/.claude/settings.json`. Encrypted. T15
- [ ] `agents`: `~/.agents/AGENTS.md`, `~/.agents/.claude/how-we-work/`, `~/.claude/CLAUDE.md`. T16

## Not migrated

- `config/go/telemetry/`: app state that got into the repo.
- `fish_variables`: fish writes it again on each change.
- `~/.Gemfile`, `~/.Gemfile.lock`, `dot_installer.rb`, `bin/update.sh`, `bin/test.sh`, `format.sh`, `.rubocop.yml`, `.ruby-version`: tools of the old installer. They go away with it.
