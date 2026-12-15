# dotfiles

A portable terminal setup for macOS: one repo that brings the same configs and colour themes to
any Mac. It is made of two small Python scripts:

- **`dot`** copies configs between this repo and the Mac you're on.
- **`theme`** switches colour themes across every app at once.

Everything lives in your home folder, so it works on managed Macs too: nothing needs admin
rights, plain Python 3.9 (the version macOS ships) is enough, and missing optional tools are
skipped.

---

## What it makes portable

Three kinds of things travel with the repo, each in its own way:

1. **App settings** are copied as files: the `dot` table below lists exactly which ones.
2. **Colour themes** are not copied at all. `theme` generates them on each Mac from a single
   choice, so every app's colours always match.
3. **Shell setup** is shared through one file that each Mac's own `~/.zshrc` loads, so the rest of
   that `.zshrc` stays untouched.

### Settings files, per app

| App | Files that travel | Stays local on each Mac |
| --- | --- | --- |
| **Neovim** | `~/.config/nvim/init.lua` (all config) and `lazy-lock.json` (exact plugin versions) | the downloaded plugins (re-installed from the lock file), the colours |
| **herdr-app** | `settings.json`, `keys.json` (all keyboard shortcuts), your own layouts and mods, plus `programs.json` and `AGENTS.local.md` once they exist (in `~/.config/herdr-app/`) | the `"theme"` key, the layouts and mods herdr ships itself, session state |
| **lazygit** | `config.yml`, in lazygit's config folder | the colour block that `theme` writes into it |
| **yazi** | `yazi.toml`, `keymap.toml`, `package.toml`, `init.lua`, your own plugins (in `~/.config/yazi/`) | `theme.toml` and flavours (generated), packages from `package.toml` (installed on apply) |
| **pi** | `settings.json`, `models.json` (in `~/.pi/agent/`) | **`auth.json`** (your login), `AGENTS.md` (each Mac's own agent instructions), the `"theme"` key, the model cache |
| **bat** | `config` and the official `.tmTheme` files (in `~/.config/bat/`) | the `ts-*` themes `theme` generates |
| **fonts** | *JetBrains Mono Tuned*, a slightly bolder cut used in herdr (in `~/Library/Fonts/`) | every other installed font |
| **zsh** | `~/.config/zsh/shared.zsh`, `~/.config/starship-simple.toml` | `~/.zshrc` itself, history, `starship.toml` |
| **Obsidian** | nothing is copied; `theme` generates matching colours in every vault it knows of | vaults, notes, plugins and all other settings |
| **Vivaldi** | nothing is copied; `theme` generates a dark and a light browser theme | bookmarks, tabs, extensions and all other settings |
| **theme** | the `theme` script (`~/.local/bin/theme`) and its theme choice (`~/.config/theme-switcher/state.json`) | rendered wallpapers, caches |

**Not portable at all:** the apps themselves (install them with Homebrew or similar), passwords
and logins, and anything else not in the table.

### What that means in practice

- **The repo wins on apply.** `dot apply` replaces each tracked file as a whole. Edits made on
  this Mac but not synced are protected: such a file is skipped and reported. Run `dot sync`
  first, or `--force` to overwrite.
- **The first apply on a Mac that already has configs** replaces every differing file with the
  repo's version, because `dot` has no record of that Mac yet. Run `dot apply -n` and `dot diff`
  first to see what would change. To keep a local version instead, run `dot sync <app>` before
  applying; this records it in the repo.
- **Nothing is lost.** Every file `apply` replaces is backed up first, to
  `~/.local/state/dot/backups/<time>/` (the last 10 runs are kept).
- **Apply also runs follow-up steps.** Neovim plugins are reset to the versions in
  `lazy-lock.json`, yazi packages are installed, bat's cache is rebuilt, and `theme apply`
  regenerates every app's colours. Any step whose tool is missing is skipped.
- **Plugin versions are pinned.** Updating Neovim plugins on one Mac changes `lazy-lock.json`.
  Sync it, and the other Macs get exactly those versions on their next apply.
- **Colours are rewritten, not merged.** Hand edits to generated files, such as yazi's
  `theme.toml` or the colour block in lazygit's config, are overwritten by the next `theme apply`.
  Change colours in `bin/theme` instead.
- **`theme` also touches macOS, Vivaldi and Obsidian.** It sets the desktop wallpaper on every
  Space and display (macOS's wallpaper store is backed up once). It also adds two themes to each
  Vivaldi profile and sets them as its dark and light themes. In every Obsidian vault it adds a
  CSS snippet, switches it on, and sets the vault to follow macOS dark/light unless it already
  has a setting.
- **Each Mac keeps its own current theme.** The theme choice is in the repo for new Macs, but
  everyday switches stay out of commits.

---

## How `dot` decides what to copy

```
  this Mac's configs  ──dot sync──▶  repo  ──git push──▶  GitHub
                      ◀─dot apply──        ◀──git pull──
```

`dot` compares the repo's copy of each file with the real file on the Mac:

- Changed only on this Mac: `dot sync` copies it into the repo.
- Changed only in the repo (pulled from another Mac): `dot apply` installs it here.
- Changed on both sides: the file is skipped and reported; `--force` overrides.

It knows which side changed because it remembers each file as it was at the last sync or apply,
in `~/.local/state/dot/base.json`.

Paths follow the apps: when `$XDG_CONFIG_HOME` is set, configs under `~/.config/` in the tables
below go there instead (and yazi's to `$YAZI_CONFIG_HOME` if set), just as the apps themselves
look there. Only `zsh/shared.zsh` and `starship-simple.toml` always stay in `~/.config/`.

---

## Everyday use

| I want to… | Run |
| --- | --- |
| save config changes I made on this Mac | `./dot sync`, then `git commit` and `git push` |
| get changes made on another Mac | `git pull`, then `./dot apply` |
| see what differs | `./dot status` |
| switch theme | `theme pick`, or `theme set <name>` |
| toggle macOS dark/light | `theme mode`, or ⌃⌥⌘D |

## First-time setup on a new Mac

```sh
git clone git@github.com:eiselin/dotfiles ~/Code/dotfiles
cd ~/Code/dotfiles
./dot apply          # installs every config, then runs `theme apply`
```

Then make sure `~/.local/bin` is on your `PATH`, which is where `theme` is installed. Load the
shared zsh setup by adding this line at the **end** of `~/.zshrc`:

```zsh
[[ -r ~/.config/zsh/shared.zsh ]] && source ~/.config/zsh/shared.zsh
```

Optionally, add the menu-bar switcher: `theme menubar install`.

---

## `dot`: sync configs

```
dot status [app ...]             which files differ, and on which side they changed
dot diff   [app ...]             show the differences (repo → this Mac)
dot sync   [app ...] [--force]   copy changes made on this Mac into the repo
dot apply  [app ...] [--force] [-n]
                                 install the repo's versions on this Mac
                                 (-n: only show what would happen)
```

Leave out the app to act on all of them, or name one or more: `./dot apply theme zsh`.

The files each app covers are listed in [Settings files, per app](#settings-files-per-app).

Theme-derived settings, such as the `"theme"` key in herdr and pi settings, are not tracked.
`dot apply` keeps the live values and runs `theme apply` afterwards to regenerate them.

---

## `theme`: one colour theme everywhere

Every app keeps following macOS light/dark by itself. `theme` decides **which** theme it uses in
each mode, and writes matching colours for herdr-app, Neovim, lazygit and delta, yazi, bat, pi,
zsh suggestions, Vivaldi, Obsidian and the desktop wallpaper.

```
theme                         show the current dark and light themes
theme list                    list every theme
theme pick                    choose interactively: search, preview with sample code,
                              live switching as you move (enter: keep, esc: undo)
theme set <family>            set a family's dark + light pair    (theme set moby)
theme set <dark> <light>      set both halves                     (theme set kanagawa-wave rose-pine-dawn)
theme dark <name>             change the dark half only
theme light <name>            change the light half only
theme apply [--now]           regenerate everything from the saved choice
theme mode [dark|light]       switch macOS dark/light (no argument: toggle)
theme wallpaper on|off        the matching wallpaper (on by default)
theme wallpaper preview       every frame of the current wallpaper on one sheet
theme menubar [install|uninstall]
                              menu-bar switcher; install also starts it at login
theme init zsh                print the zsh hook (already included in zsh/shared.zsh)
```

Short names work: `mocha`, `dawn`, `gruv`, `rose`, `matte`, …

**Families** (a dark and a light theme that belong together): tokyonight, catppuccin, gruvbox,
gruvbox-material, rose-pine, everforest, edge, melange, cyberdream, kanagawa, flexoki, nightfox, ayu, github, onedark,
solarized, solarized-osaka, night-owl, **moby** (Night Owl softened: low contrast on dark silver by night, dimmer paper by day),
monokai, dracula, modus, oxocarbon, sonokai and matte-black (both dark only).

**Menu bar:** ⌃⌥⌘T opens the theme search window, ⌃⌥⌘D toggles dark/light.

### What happens when you switch

| App | How it changes |
| --- | --- |
| herdr-app, Neovim | at once (Neovim watches the theme choice and reloads) |
| lazygit | when you go back to it |
| yazi | windows started with `y` restart in the same folder |
| zsh | the autosuggestion grey updates at the next prompt |
| Vivaldi | the next time you quit and reopen it; `theme apply --now` restarts it for you, reopening your last session |
| wallpaper | rendered in the background in about 40 s; it follows the sun (night, twilight, day) |

Vivaldi rewrites its settings file when it quits, so `theme` can't change them while it runs. A
small background job waits for you to quit Vivaldi (Cmd-Q) and writes the theme then. Closing
the window is not enough.

### Where its colours go

Each palette is stored inside `bin/theme`, so the script alone carries every theme. It writes:

| App | File |
| --- | --- |
| herdr-app | `~/.config/herdr-app/themes/<name>.json`, plus its settings |
| Neovim | `~/.config/nvim/lua/theme_switcher/` |
| lazygit / delta | the colour block in lazygit's `config.yml`, `~/.config/delta/lazygit.gitconfig` |
| yazi | `~/.config/yazi/flavors/ts-<name>.yazi` and `theme.toml` |
| bat | `~/.config/bat/themes/ts-<name>.tmTheme` (where bat has no official theme) |
| pi | `~/.pi/agent/themes/<name>.json` |
| zsh | `~/.local/share/theme-switcher/init.zsh`, `~/.cache/theme-switcher/zsh-suggest` |
| Vivaldi | two themes in each profile's `Preferences` |
| Obsidian | a `theme-switcher.css` snippet in each vault's `.obsidian/snippets/`, switched on in its `appearance.json` (a community theme stays; the snippet only fills in what it leaves to the defaults) |
| wallpaper | `~/.local/share/theme-switcher/wallpapers/ts-*.heic` |

### Optional tools

On a Mac without them, the parts that need them are skipped with a note:

- **fzf:** the search and preview in `theme pick`;
- **swiftc** (Xcode Command Line Tools): the wallpaper and the menu bar;
- **a login item:** starting the menu bar at login.

---

## zsh

Each Mac keeps its own `~/.zshrc`. The parts worth sharing live in `zsh/shared.zsh`, and the
`.zshrc` loads it with one line at the end. That file sets up:

- `~/.local/bin` on `PATH`;
- a long, shared history;
- case-insensitive completion;
- mise and starship (with a simpler prompt inside git repos);
- the `lg` and `nv` aliases, with nvim as the editor;
- the `theme` hook: completion, the `y` yazi wrapper and themed autosuggestions;
- fzf, and zoxide as `cd`;
- the autosuggestions and syntax-highlighting plugins.

It only adds things:

- Every tool is optional and skipped when it isn't installed.
- It doesn't redo what the `.zshrc` already set up, such as compinit or plugins that are
  already loaded.
- Plugins come from Homebrew, or from `~/.zsh/<name>` when there is no Homebrew:

  ```sh
  git clone https://github.com/zsh-users/zsh-autosuggestions ~/.zsh/zsh-autosuggestions
  ```

If a Mac already handles something its own way, skip that section by setting
`ZSH_SHARED_SKIP` before the source line:

```zsh
ZSH_SHARED_SKIP=(starship mise history)   # sections: path history completion mise starship
                                          # aliases editor theme fzf zoxide plugins
[[ -r ~/.config/zsh/shared.zsh ]] && source ~/.config/zsh/shared.zsh
```

---

## Good to know

- Never commit `pi/auth.json`. `dot` doesn't track it.
