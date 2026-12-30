<div align="center">

# dotfiles

**A scrolling Wayland desktop on CachyOS, coloured by the wallpaper**

[![CachyOS](https://img.shields.io/badge/CachyOS-Linux-8aadf4?style=flat-square&logo=archlinux&logoColor=white)](https://cachyos.org/)
[![Umbriel](https://img.shields.io/badge/Umbriel-compositor-c6a0f6?style=flat-square)](https://docs.noctalia.dev/umbriel/)
[![Noctalia](https://img.shields.io/badge/Noctalia-shell-f5a97f?style=flat-square)](https://docs.noctalia.dev/)
[![fish](https://img.shields.io/badge/fish-shell-a6da95?style=flat-square)](https://fishshell.com/)
[![chezmoi](https://img.shields.io/badge/chezmoi-managed-8bd5ca?style=flat-square)](https://www.chezmoi.io/)

[Setup](#setup) · [What's here](#whats-here) · [Keybinds](#keybinds) · [Scripts](#scripts) · [Desktop](#desktop) · [Gaming](#gaming-and-video) · [Maintenance](#maintenance)

![Desktop with a Ghostty terminal and Waterfox side by side under the Noctalia bar](.github/assets/desktop.webp)

</div>

## At a glance

| Part | In use |
| --- | --- |
| **Compositor** | [Umbriel](https://docs.noctalia.dev/umbriel/), scrolling layout |
| **Shell** | [Noctalia](https://docs.noctalia.dev/): bar, launcher, notifications, lock screen |
| **Login** | [greetd](https://sr.ht/~kennylevinsen/greetd/) with [Noctalia Greeter](https://github.com/noctalia-dev/noctalia-greeter) |
| **Terminal** | [Ghostty](https://ghostty.org/), fish, Starship (Catppuccin Macchiato), Maple Mono |
| **Files** | [Luciole](https://github.com/noctalia-dev/luciole), and Yazi in the terminal |
| **Editors** | Kate, and micro in the terminal |
| **Browser / video** | Waterfox / mpv |
| **Hardware** | AMD GPU, 3440x1440 HDR ultrawide + 2560x1440, both 165 Hz |

- **One palette everywhere.** Noctalia takes colours from the wallpaper and themes Umbriel, Ghostty, Luciole, GTK and Yazi.
- **HDR only when needed.** The desktop stays SDR and switches for fullscreen HDR games and videos.
- **Game streaming on its own screen.** Sunshine gets a virtual display sized to the client, so the monitors keep their layout.

## Setup

> [!WARNING]
> This is set up for one machine. Monitor names, `/home/alex` paths and some
> hardware rules are hard-coded, and applying it runs scripts that use `sudo`
> to write to `/etc`, including the login screen. Look before you apply.

**1. Install the packages** (CachyOS repos):

```sh
sudo pacman -S --needed chezmoi \
  umbriel noctalia noctalia-greeter greetd greetd-tuigreet xdg-desktop-portal-umbriel polkit-kde-agent \
  ghostty fish cachyos-fish-config starship fzf zoxide fd bat chafa micro yazi lazygit btop fastfetch \
  waterfox-bin luciole gvfs-mtp kate mpv yt-dlp ffmpeg fdkaac satty grim slurp wl-clipboard libnotify \
  jq python python-pillow tesseract tesseract-data-eng ddcutil fcitx5 fcitx5-chinese-addons noto-fonts-cjk \
  sunshine mangohud gamemode umu-launcher tailscale ocean-sound-theme
```

[Maple Mono](https://github.com/subframe7536/maple-font) is installed by hand.

**2. Check, then apply:**

```sh
chezmoi init ikuu/dotfiles
chezmoi diff
chezmoi apply
```

**3. Optional:** set the weather location in `~/.config/chezmoi/chezmoi.toml`,
which stays out of this repo:

```toml
[data]
weather_location = "Your town"
```

## What's here

| Path | What |
| --- | --- |
| [`.config/umbriel`](dot_config/umbriel) | Compositor config, split into `cfg/*.toml`, plus helper scripts and the border effect |
| [`.local/state/noctalia`](dot_local/private_state/private_noctalia) | Noctalia's live settings |
| [`.local/share/noctalia/plugins`](dot_local/share/noctalia/plugins) | `file-search` plugin (`/f` in the launcher) |
| [`.local/share/luciole/scripts`](dot_local/share/private_luciole/private_scripts) | Luciole's right-click [scripts](#luciole) |
| [`.config/fish`](dot_config/fish), [`starship.toml`](dot_config/starship.toml), [`fzf`](dot_config/fzf) | Shell and prompt |
| [`.config/ghostty`](dot_config/ghostty) | Terminal |
| [`.config/luciole`](dot_config/private_luciole), [`yazi`](dot_config/yazi) | File managers |
| [`.config/mpv`](dot_config/private_mpv) | mpv with an HDR profile and automatic cropping |
| [`.config/environment.d`](dot_config/environment.d), [`MangoHud`](dot_config/MangoHud) | Proton, HDR and shader cache settings, and the game overlay |
| [`.config/sunshine`](dot_config/sunshine), [`systemd`](dot_config/systemd/user) | Game streaming |
| [`.config/fcitx5`](dot_config/fcitx5), [`autostart`](dot_config/autostart) | Pinyin input, started by Umbriel |
| [`anki.desktop`](dot_local/share/private_applications/anki.desktop) | Anki launcher that makes Pinyin work in card typing boxes |
| [`.local/bin`](dot_local/bin) | [Scripts](#scripts) |
| [`.claude`](private_dot_claude) | [Claude Code](#claude-code) hooks and theme |
| [`system/`](system) | Files for `/etc` and the greeter, installed by [`.chezmoiscripts`](.chezmoiscripts) |

## Keybinds

`Mod` is Super. `Mod+Shift+Escape` shows the full cheatsheet, and everything is
defined in [`keybinds.toml`](dot_config/umbriel/cfg/keybinds.toml).

| Keys | Action |
| --- | --- |
| `Mod+Return` | Terminal |
| <code>Mod+&#96;</code> | Drop-down terminal |
| `Mod+D` | Launcher |
| `Mod+B` / `Mod+E` / `Mod+X` | Waterfox / Luciole / Kate |
| `Mod+Q` | Close window |
| `Mod+Arrows` | Move focus |
| `Mod+1-9` / `Mod+Shift+1-9` | Go to workspace / send window there |
| `Mod+O` | Overview |

<details>
<summary><b>Windows and columns</b></summary>

| Keys | Action |
| --- | --- |
| `Mod+Shift+Left/Right` | Move column |
| `Mod+Shift+Up/Down` | Reorder within a stack |
| `Mod+Ctrl+Shift+Left/Right` | Stack into the neighbouring column, press again to pull out |
| `Mod+R` / `Mod+Shift+R` | Next / previous width preset |
| `Mod+Minus` / `Mod+Equal` | Narrower / wider |
| `Mod+Ctrl+F` | Widen column to fill the free space |
| `Mod+Ctrl+R` | Next height preset (stacked windows) |
| `Mod+Shift+Minus` / `Mod+Shift+Equal` | Shorter / taller (stacked windows) |
| `Mod+F` / `Mod+M` / `Mod+Shift+F` | Full column width / maximize to edges / fullscreen |
| `Mod+T` / `Mod+Shift+T` | Toggle floating / switch focus between floating and tiled |
| `Mod+P` | Pin |
| `Mod+W`, `Mod+Alt+Left/Right` | Tabbed column, switch tabs |

</details>

<details>
<summary><b>Workspaces and monitors</b></summary>

| Keys | Action |
| --- | --- |
| `Mod+Tab` | Last workspace |
| `Mod+Wheel`, `Mod+Ctrl+Up/Down` | Previous / next workspace |
| `Mod+Shift+O` | Every window from all workspaces and monitors |
| `Mod+Ctrl+Left/Right` | Focus the other monitor |
| `Mod+Comma` / `Mod+Period` | Send window to the left / right monitor |
| `Mod+Shift+Comma` / `Mod+Shift+Period` | Send the whole workspace to the left / right monitor |

</details>

<details>
<summary><b>Launcher, panels and session</b></summary>

| Keys | Action |
| --- | --- |
| `Mod+Shift+D` / `Mod+Semicolon` | File search / emoji picker |
| `Mod+S` / `Mod+Shift+S` | Control center / Noctalia settings |
| `Mod+V` / `Mod+Ctrl+V` | Clipboard history / clear it |
| `Alt+Tab` | Window switcher |
| `Mod+Ctrl+Escape` | btop |
| `Ctrl+Alt+M` | Mute |
| `Mod+Alt+L` / `Mod+Shift+Q` | Lock / session menu |
| `Mod+Escape` | Get keybinds back if a fullscreen app grabbed them |
| `Ctrl+Alt+Delete` | Quit Umbriel (asks first) |

Focus, move and monitor binds use `allow_when_inhibited`, so they keep working
when an app grabs the keyboard.

</details>

<details>
<summary><b>Screenshots, OCR and speech</b></summary>

| Keys | Action |
| --- | --- |
| `Ctrl+Shift+1` / `2` / `3` | Screenshot a region / window / monitor, opened in Satty |
| `Ctrl+Shift+4` | Copy the text in a region (OCR) |
| `Mod+Z` / `Mod+Shift+Z` | Read highlighted Mandarin aloud / slowly |
| `Mod+Ctrl+Z` | Read it aloud and save it to the Obsidian vault |

</details>

## Scripts

| Script | What it does |
| --- | --- |
| [`flac-convert`](dot_local/bin/executable_flac-convert) | Converts every FLAC under the current folder to 320k AAC in parallel, with tags and cover art. Only deletes an original once the copy checks out |
| [`comic-thumbnailer`](dot_local/bin/executable_comic-thumbnailer) | Comic covers for file managers. Reads only the index and cover of zip comics, so it's quick over the network |
| [`ocr-region`](dot_local/bin/executable_ocr-region) | Select part of the screen and copy the text in it |
| [`speak-selection`](dot_local/bin/executable_speak-selection) | Reads highlighted text aloud with Azure's Mandarin voice |
| [`fzf-preview.sh`](dot_local/bin/executable_fzf-preview.sh) | File and image previews in fzf |
| [`copy-to-phone`](dot_local/bin/executable_copy-to-phone) | Sends a file to a phone over Tailscale |
| [`bloodborne.sh`](dot_local/bin/executable_bloodborne.sh), [`wow.sh`](dot_local/bin/executable_wow.sh) | Game launchers |

**Fish functions:** `fz` (find and open files), `lg` (lazygit), `usage` (Claude,
Codex and Azure quotas), `monitor-input` (switch the monitor's input),
`boot-windows` and `firmware` (reboot into Windows or the BIOS).

## Desktop

### Umbriel

`config.toml` only includes the files in `cfg/`:

| File | Contents |
| --- | --- |
| [`general.toml`](dot_config/umbriel/cfg/general.toml) | Autostart and environment |
| [`display.toml`](dot_config/umbriel/cfg/display.toml) | Monitors, VRR and HDR |
| [`input.toml`](dot_config/umbriel/cfg/input.toml) | Flat mouse acceleration, focus follows mouse, top-left hot corner |
| [`layout.toml`](dot_config/umbriel/cfg/layout.toml) | Scrolling layout, width presets, workspace back-and-forth |
| [`appearance.toml`](dot_config/umbriel/cfg/appearance.toml) | Square corners, borders, blur |
| [`keybinds.toml`](dot_config/umbriel/cfg/keybinds.toml) | All keybinds (this replaces Umbriel's defaults) |
| [`rules.toml`](dot_config/umbriel/cfg/rules.toml) | Window and layer rules, drop-down terminal, streaming |

Most changes apply on save. Autostart and environment changes need an Umbriel
restart.

<details>
<summary><b>Helper scripts and border effect</b></summary>

- **`scripts/column-fill.py`** (`Mod+Ctrl+F`): Umbriel has no "expand to
  available width", so this works it out. It assumes `gap = 8` and
  `border_width = 3`; update `GAP` and `BORDER` if those change.
- **`scripts/fullscreen-own-workspace.py`** (autostart): a window that goes
  fullscreen within 60 seconds of opening moves to the empty workspace at the
  end of its monitor. Window rules can't match fullscreen.
- **`effects/gradient/`**: the focused window's border, a 45° gradient between
  Noctalia's two accent colours. It's blended in Oklab, with the accents pushed
  slightly apart (`SPREAD` in the shader) as they're often close.
  `gradient-glow` (in use) adds a soft light; `gradient` is the same without it.

</details>

### Noctalia

Noctalia reads `~/.local/state/noctalia/settings.toml`. Change settings in its
own window (`Mod+Shift+S`) or with:

```sh
noctalia msg config-get lockscreen             # show a section
noctalia msg config-set bar.default.radius 0   # change a value
```

<details>
<summary><b>What's changed from the defaults, and how it's tracked</b></summary>

- Square corners throughout, matching Umbriel and Luciole.
- A shorter bar (20% margin at each end), 90% opaque, with media and the window
  title in the centre and the clock on the right. Network name hidden.
- No lock screen transition. Notifications follow the focused monitor.
- Plugins: `umbriel-companion`, `tailscale` and the local `file-search`.
- Colour templates: gtk3, gtk4, ghostty, umbriel, luciole (built in) and yazi
  (community).

The repo copy is a template, because the weather location comes from
`chezmoi.toml`. Copy changes across with `chezmoi edit`, not `chezmoi add`,
which would drop the template. While streaming, Noctalia adds lock screen
widgets for the `sunshine` output; leave those out.

</details>

### Luciole

The default for folders, and the Open/Save dialog through
`xdg-desktop-portal-umbriel`.

- [`config.toml`](dot_config/private_luciole/config.toml) holds the main
  preferences. Luciole never writes to it.
- [`settings.toml`](dot_config/private_luciole/private_settings.toml) is written
  by the Settings window (`Ctrl+,`) and wins over `config.toml`. Run
  `chezmoi re-add` after changing something there.
- Android devices only show in the sidebar with `gvfs-mtp` installed. Restart
  Luciole after adding it. If a device won't mount, KDE is probably holding it:
  close Dolphin, run `kquitapp6 kiod6`, then replug the device.
- Right-click → Scripts → [Run AppImage without installing](dot_local/share/private_luciole/private_scripts/executable_Run%20AppImage%20without%20installing)
  makes an AppImage executable and runs it. Double-clicking one opens the
  CachyOS package installer instead.
- All options: [configuration reference](https://github.com/noctalia-dev/luciole/blob/main/docs/user/configuration.md).

### Login screen

Noctalia Greeter lists the sessions in `/usr/share/wayland-sessions`. Its
wallpaper and colours come from Noctalia: Settings → Security → Noctalia
Greeter, or `noctalia msg greeter-sync`.

> [!TIP]
> **If the greeter won't start:** switch to a TTY with `Ctrl+Alt+F2`, change
> `command` in `/etc/greetd/config.toml` to the commented tuigreet line, then
> run `sudo systemctl restart greetd`.

<details>
<summary><b>How it's installed</b></summary>

- `run_onchange_after_greetd.sh` installs both files below and creates the
  greeter's state in `/var/lib/noctalia-greeter`.
- [`config.toml`](system/etc/greetd/config.toml) goes to `/etc/greetd/`. A new
  greeter needs a reboot, because restarting greetd ends the running session.
- [`greeter.toml`](system/var/lib/noctalia-greeter/greeter.toml) overrides the
  synced settings. It darkens the wallpaper on each monitor so the clock stays
  readable. Log out to see changes.

</details>

## Gaming and video

### HDR

The ultrawide (DP-1) uses `hdr = "auto"`: HDR turns on only for fullscreen HDR
content, and the screen goes black for 2-3 seconds while it switches. To check,
run `umbriel color | head -3` and look for `active yes`.

- **mpv:** `vo=gpu-next` with an automatic `[hdr]` profile that targets 1000 nits.
- **Games:** `PROTON_ENABLE_WAYLAND=1` and `DXVK_HDR=1` in
  [`gaming.conf`](dot_config/environment.d/gaming.conf). Games running through
  XWayland can't use HDR.
- **Per game:** `DXVK_NO_HDR=1` turns HDR off, and `PROTON_ENABLE_WAYLAND=0`
  falls back to XWayland.

### Streaming

[Sunshine](https://github.com/LizardByte/Sunshine) to Moonlight, based on
Umbriel's [streaming guide](https://github.com/noctalia-dev/umbriel/blob/main/docs/user/streaming.md).
Quit in Moonlight ends the session; disconnecting leaves it running.

<details>
<summary><b>Set up on a new machine</b></summary>

```sh
systemctl --user enable --now sunshine
sudo ufw allow 47984,47989,48010/tcp
sudo ufw allow 47998:48000,48002,48010/udp
```

Then set a login at <https://localhost:47990> and pair Moonlight.

</details>

<details>
<summary><b>How it works</b></summary>

- [`umbriel-output.sh`](dot_config/sunshine/executable_umbriel-output.sh) runs
  around every session. It creates and removes the virtual output, and puts
  Steam's main window back where it was when Big Picture closes.
- `rules.toml` sends Big Picture and Proton games to the stream. Proton games
  running natively on Wayland also need
  `WAYLANDDRV_PRIMARY_MONITOR=sunshine %command%` in their launch options.
- MangoHud is turned off for Sunshine, because it crashes the video encoder.

</details>

## Maintenance

```sh
chezmoi status                  # what differs from the repo
chezmoi re-add                  # copy live changes into the repo
umbriel config validate
noctalia config validate
luciole config validate ~/.config/luciole/config.toml
```

**Not tracked on purpose:** colour files generated from the wallpaper,
Sunshine's keys and logins, and `fish_variables`.

### Claude Code

`modify_settings.json` sets only the theme and hooks in
`~/.claude/settings.json` and leaves the rest of the live file alone, because
that holds private notes and this repo is public. The hooks play a sound when a
long task finishes or Claude needs attention.

> [!CAUTION]
> Don't `chezmoi add ~/.claude/settings.json`: it would put the whole file in
> this repo. Use `chezmoi edit --apply ~/.claude/settings.json` instead.
