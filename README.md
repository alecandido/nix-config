# Nix configuration

My own nix settings.

## Installation

For a new NixOS system, install with Calamares from USB drive, then follow [this
guide](./nixos-to-flake.md) to start using flakes.

## Configurations location

### Common to all suitable systems

- home-manager: `home/`
- NixOS: `etc/nixos/`
- darwin: `etc/darwin/`

### Common to most system

They are in the location mentioned in the above section, but their value could be
conditioned, or directly extracted, from configurations defined in `systems/`.

### System-specific

In this case, the configuration is directly defined in `systems/`, without the overhead
of defining a new option in a module, and then setting in the common one.

## Development shells

The shared Home Manager configuration installs `devenv` with automatic shell
reloading disabled by default on Linux and macOS, including shell
auto-activation. This avoids the reloadable-shell PTY redraw issue observed
over SSH. Development tools and tasks remain available.

Use `devenv shell --reload` to opt in for a particular invocation.
`devenv shell --no-reload` remains valid. The default is implemented by a package
wrapper because devenv's global user configuration does not support `reload`;
no project `devenv.yaml` needs changing.

## SSH terminal compatibility

On macOS, the shared shell environment includes the manually installed
`/Applications/Ghostty.app` terminal definitions in `TERMINFO_DIRS`, preserving
the existing search paths and system fallback. This lets Zsh recognize
`xterm-ghostty` when connecting over SSH, without disabling autosuggestions.
After rebuilding, reconnect so the login shell reloads its terminal capabilities.

## Niri desktop

### Remote applications

`rose-oasis` provides two independent Xpra builds: stock `xpra` for stable X11
sessions, and `xpra-wayland` with the experimental native Wayland server compiled
in. Neither replaces nor captures the local Niri desktop. They can run
simultaneously on different session numbers. Experimental failures do not
replace the stock X11 executable or change its defaults.

`ocopoli` has the Xpra Linux client; `donaldville` has the official ARM macOS app
and an `xpra` command, packaged directly from its checksummed upstream DMG.
No XQuartz is needed. Normal macOS security approval may be required on first
launch; the package does not disable Gatekeeper. Both clients have an SSH entry
for `rose-oasis`, using `alessandro` and the Tailscale MagicDNS hostname. All three
machines must be connected to the tailnet, and its policy must permit SSH.
Ordinary OpenSSH is used; no graphical TCP listener or extra firewall port is
enabled. LAN access can instead use a resolvable LAN hostname/IP.

After rebuilding the respective machines, start a persistent X11 session from
either client (replace `your-x11-app` with an installed executable):

```sh
ssh rose-oasis
xpra seamless :100 --backend=x11 --start='env GDK_BACKEND=x11 QT_QPA_PLATFORM=xcb MOZ_ENABLE_WAYLAND=0 your-x11-app'
exit
xpra attach ssh://rose-oasis/100
```

For an experimental native Wayland session, use a different number:

```sh
ssh rose-oasis
xpra-wayland seamless :101 --backend=wayland --start=your-wayland-app
exit
xpra attach ssh://rose-oasis/101
```

Detach using the Xpra client menu; applications keep running. Attach again from
either client to resume. To stop a session and its applications:

```sh
ssh rose-oasis xpra stop :100
ssh rose-oasis xpra-wayland stop :101
```

The backend is chosen per session, not per application: use X11-capable apps in
`:100` and native Wayland apps in `:101`. X11 and Wayland applications do not
automatically share one compositor. Toolkit flags may be needed for individual
apps. Single-instance applications may reuse an existing local process instead
of opening in the remote session; use a separate profile or the application's
new-instance option. GPU acceleration, portals, conferencing and native Wayland
forwarding remain application-dependent.

Waypipe is already installed on both Linux hosts. For direct native Wayland
forwarding, run this from a terminal in `ocopoli`'s GNOME session:

```sh
waypipe ssh rose-oasis your-wayland-app
```

This is independent of Xpra, requires no Niri display access, and is not the
persistent/reconnectable path. `donaldville` uses Xpra instead of waypipe.

### Microsoft Teams

`plan.apps.teams.enable = true` on a NixOS host enables Teams and its
PipeWire/portal plumbing, forwarding `plan.teams.enable = true` to Home Manager.
It is enabled on `rose-oasis` (Niri) and `ocopoli` (GNOME); other hosts remain
unchanged. Standalone Linux Home Manager configurations can enable
`plan.teams.enable` independently, with screen-sharing portals supplied by the
host system.

Launch **Microsoft Teams** or `ms-teams`. This replaces `teams-for-linux` with a
Wayland Chromium app using `${XDG_DATA_HOME:-~/.local/share}/teams-profile`,
separate from personal browsing. Existing Teams-for-Linux sessions are not
migrated. `msteams:` meeting links use this profile; ordinary HTTPS links keep
using the default browser. You can explicitly open an HTTPS Teams meeting link
with `ms-teams 'https://teams.microsoft.com/l/meetup-join/...'`.
Activation updates only the `msteams:` default handler in the existing writable
`mimeapps.list`, preserving other associations. If `xdg.mimeApps.enable` is
explicitly enabled, the Teams association joins its declarative defaults instead.

On first login, allow notifications, microphone and camera in this profile,
and enable Teams' desktop notifications in its settings. Keep the window open
on its workspace; this is not a tray client and closing it stops incoming
alerts. Background timer/renderer throttling is disabled, and native Chromium
notifications use the existing desktop notification service (Noctalia on Niri,
GNOME Shell on GNOME). Do not disturb, Teams account settings, network/session
expiry and notification permissions can still suppress alerts. After switching,
test an incoming message and call while working on another workspace, and test
screen sharing with the portal chooser; these require a live Teams login.

Only when both Teams and Niri are enabled, Teams opens full-width on `4-comms`.
Rules match both `ms-teams` and Chromium's URL-derived Wayland app IDs (`--class`
does not override the app ID of Chromium app windows).
Secondary `Microsoft Teams Notification` windows float at the top-right without
taking focus, and shared windows receive a green border. Floating windows are
not sticky across Niri workspaces: native desktop notifications, not these
optional web popups, deliver off-workspace alerts. Teams chat remains hidden
from screencasts like other messaging windows. Explicit GNOME ScreenCast and
Screenshot portal routes are added only for Teams+Niri, preserving the GTK
file chooser and existing portal routes.

If Vicinae still offers the removed **Microsoft Teams for Linux** entry after
switching, refresh its application list with `systemctl --user restart vicinae`.

`plan.desktop = "niri"` in a NixOS host selects Niri instead of GNOME and enables
`plan.niri.enable` in Home Manager. The default remains `"gnome"`; only
`rose-oasis` opts in. GDM remains the login screen. After rebuilding, log out
and select the Niri session.

Noctalia supplies the bar, notifications, wallpaper controls, lock
screen and idle management, replacing Waybar, Fuzzel, Mako and Swayidle/Swaylock.
It uses the Noctalia package already pinned in nixpkgs, with a Nord dark palette
and otherwise mostly upstream visual defaults. Soteria remains the Polkit agent.
Nautilus (Files) is available from the launcher and handles folders by default;
GVfs and UDisks provide network-share and removable-drive support. The existing
GTK file chooser remains unchanged. This setup is enabled only for Niri.
GTK applications, including Firefox's browser UI, use Inter at 10 points;
terminal fonts and website font preferences remain unchanged.

### OpenConnect VPN

On Niri, NetworkManager's OpenConnect plugin and `nm-connection-editor` are
available. After rebuilding and logging back in, launch **Advanced Network
Configuration** (or `nm-connection-editor`), add an OpenConnect VPN, and set its
gateway and protocol to match your existing `openconnect` command. Leave
automatic connection disabled for manual activation.

Saved VPN profiles appear in Noctalia's **Network** panel. Use the plug button
next to the profile to connect and the unplug button to disconnect. The section
switch turns off all active VPN profiles; turning it back on shows the profiles
without automatically connecting them. `nm-applet` runs in the graphical session
to provide VPN authentication dialogs, with its duplicate tray icon hidden.
Home Manager starts the agent on activation when the graphical session is
already running, as well as on subsequent logins.
Passwords and one-time codes belong in those dialogs, not in Nix configuration
or the public-readable Nix store. Authentication depends on the VPN server;
browser-based SSO and custom OpenConnect scripts may need additional setup.
An existing standalone `openconnect` tunnel is not a saved NetworkManager VPN:
disconnect it before activating the new profile.

### OpenVPN

On Niri, NetworkManager's OpenVPN plugin is also available. After rebuilding,
import a config file as a saved profile:

```sh
nmcli connection import type openvpn file /path/to/config.ovpn
nmcli connection modify <name> connection.autoconnect no
```

(or open the **Network Manager** entry in Vicinae, which launches
`nm-connection-editor`, and use **+** → **Import a saved VPN configuration**). The profile is named after the file. If it needs a username
and password, enter them in the editor or leave them unset so the `nm-applet`
agent asks on connect. Imported profiles appear in Noctalia's **Network** panel
alongside OpenConnect ones. Certificates and keys referenced by the `.ovpn` are
used by path, so keep them in a stable location (e.g. `~/.local/share/openvpn/`)
and out of this repository.

### Launcher

Vicinae provides the application and file launcher on `Super+D`, `Super+Space`,
and the bar's launcher button, using the cached nixpkgs package and Nord dark
theme. It runs as a graphical-session-bound user service on every NixOS host,
including GNOME; macOS is unchanged. On GNOME, open it from the applications
overview; existing GNOME shortcuts are unchanged.
File results appear in the main search; **Search Files** opens a dedicated view.
Its indexer scans the home directory locally; the first scan may take time.
Configure search paths and exclusions in Vicinae's extension settings.
Clipboard history remains disabled. Vicinae's GUI settings stay writable, but
the declarative theme, root file search, favorites and clipboard policy take
precedence through `VICINAE_OVERRIDES`.

Nix, Firefox (bookmarks/history), GitHub, and Bitwarden extensions are built from a
pinned upstream revision and installed declaratively on NixOS hosts. The Niri
extension is installed only with Niri. GitHub
requires a personal access token entered in its extension preferences; never
put the token in Nix settings, which are copied to the public-readable Nix store.

Bitwarden uses the separately authenticated `rbw` client, with `pinentry-qt`
available for graphical password prompts. Its account configuration and vault
remain outside the Nix store. Home Manager enforces a five-minute `rbw` auto-lock
timeout while preserving the other account settings. Changing the timeout stops
the current agent, so the next vault access requires unlocking again.

After rebuilding, configure and authenticate it once:

```sh
rbw config set email "your-bitwarden-email"
rbw config set pinentry "$(command -v pinentry-qt)"
rbw register
rbw login
rbw sync
```

`rbw register` is required for the official Bitwarden service and prompts for
your personal API key. For EU-hosted accounts, first run
`rbw config set base_url https://api.bitwarden.eu`.
Open **Browse Bitwarden Vault** in Vicinae to search entries.

For live Firefox tabs, the
[Vicinae browser companion](https://addons.mozilla.org/en-US/firefox/addon/vicinae/)
is installed declaratively on NixOS hosts. Restart Firefox after rebuilding.
The signed companion is pinned to 1.0.0 for compatibility with Vicinae 0.29.2;
automatic updates are disabled for this addon because 1.2.0 uses incompatible IPC.
Vicinae supplies the native messaging bridge when it starts.
Open Vicinae, choose **Search Browser Tabs**, search a title or URL, and press
Enter to focus the selected tab. No BroTab installation is needed.

The reusable desktop lives in `home/niri/`. Monitor identities and geometry live
only in `systems/nixos/rose-oasis/home/niri.nix`. The exact EDID strings are
hardware identifiers, not credentials. Check them after logging in with:

```sh
niri msg outputs
niri validate
```

The 4K monitor uses the highest advertised refresh rate at 125% scale. Actual
refresh depends on the KVM/link bandwidth. The portrait monitor uses its
advertised 59.951 Hz mode at 100% scale, immediately to the left; change `"270"`
to `"90"` in the host file to reverse its rotation.

Positions use logical pixels: the primary is `3072x1728` at `(0, 0)`, and the
portrait screen is `1440x2560` at `(-1440, -416)`, centered vertically against the
primary. Adjust `position` in the host file to fine-tune the physical arrangement.

Niri and GTK applications use the installed Adwaita cursor theme at size 24.
Without an available theme, Niri's fixed-size fallback cursor can look oversized
on the unscaled portrait display. Rose-oasis uses the Asia/Dubai timezone and
English (US) locale defaults, without the shared Italian regional overrides.

For interactive drag-and-drop arrangement, run this from the repository inside
Niri:

```sh
nix run --inputs-from . nixpkgs#wdisplays
```

GUI changes affect the running session, not the Nix configuration. Inspect the
result with `niri msg outputs` and copy the desired positions into the host file
to make them persistent; reconnects or config reloads can restore declared
settings.

| Super binding | Action |
| --- | --- |
| `1` / `2` / `3` / `4` / `5` | code / web / work / comms / aux |
| `Shift+1` through `Shift+5` | Send the focused column to that named workspace |
| `H J K L` / `Shift+H J K L` | Focus / move columns and stacked windows |
| `Ctrl+H L` / `Ctrl+Shift+H L` | Focus monitor / send column to monitor |
| `,` / `.` / `[` / `]` | Consume/expel adjacent windows / stack/unstack |
| `R` / `Shift+R` / `F` / `Shift+F` / `C` | Width / height / maximize / fullscreen / center |
| `Return` / `D` or `Space` / `Q` | Ghostty / Vicinae launcher / close |
| `S` / `Shift+,` | Control center / Noctalia settings |
| `Tab` / `O` / `Shift+/` | Previous workspace / overview / binding help |
| `PageUp` / `PageDown` | Focus the workspace above / below |
| `Shift+PageUp` / `Shift+PageDown` | Move the column to the workspace above / below |
| `V` / `Shift+V` | Toggle window floating / switch floating-tiled focus |
| `Alt+L` / `Shift+S` / `Shift+E` | Lock / suspend / quit |

`Print`, `Super+Print`, and `Alt+Print` capture a selection, screen, and window.
Volume and brightness keys use Noctalia's controls and OSDs. Media keys control
Noctalia's active player: play/pause, dedicated pause, stop, next and previous
track; these controls also work while locked. `ddcutil` is available
for supported external-monitor brightness controls. Idle locks after 10 minutes.
While locked, monitors turn off after 5 seconds of inactivity and wake on input;
the unlocked screen-off timeout remains 15 minutes. Noctalia locks before sleep using the existing login PAM
stack. Noctalia runs as one systemd user service tied to the graphical session.

Open settings with `Super+Shift+,` to choose wallpapers and customize the shell.
Declarative overrides belong in `plan.niri.noctaliaSettings`, for example:

```nix
plan.niri.noctaliaSettings = {
  theme.builtin = "Catppuccin";
  bar.main.position = "bottom";
};
```

These settings merge with Noctalia's built-in defaults. GUI changes are saved
separately in `~/.local/state/noctalia/settings.toml` and take precedence over the
declarative layer; remove the corresponding GUI overrides when a Nix change
appears to be ignored. Clipboard history is disabled unless explicitly enabled.

Mail/chat and standalone password-manager windows are blocked from screencasts.
This does not hide notification text, bar titles, browser-extension popups, or
third-party screenshot previews; avoid showing sensitive content there.

Every Home Manager build validates both Niri's KDL and Noctalia's TOML with the
pinned binaries:

```sh
# On Linux, build just the validated config without activating anything:
nix build '.#nixosConfigurations.rose-oasis.config.home-manager.users.alessandro.xdg.configFile."niri/config.kdl".source' --no-link
# Build the complete Home Manager configuration:
nix build .#nixosConfigurations.rose-oasis.config.home-manager.users.alessandro.home.activationPackage --no-link
```
