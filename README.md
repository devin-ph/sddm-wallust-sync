# sddm-wallust-sync

An SDDM login screen that follows the desktop's wallpaper. The greeter shows the last wallpaper the desktop activated, blurred like the lock screen, with the lock screen's clock, date, password field and colours.

![The login screen over the Lofoten sample wallpaper](docs/screenshot.jpg)

It is the system half of the login screen in [dotfiles](https://github.com/devin-ph/dotfiles): there, `theme-update` stages each new login screen in the user's state, and this repo publishes it where the greeter can read it. Every wallpaper change updates the login screen with no root action.

## How it works

```
theme-update (user)                     wallust-sddm-sync.path (root)
  ~/.local/state/theme/sddm/              watches checksum
    background.jpg                  ─►    wallust-sddm-sync validates the staging
    theme.conf                            /var/lib/sddm-theme/gen-<digest>/
    checksum   (written last)             /var/lib/sddm-theme/current ─► greeter
```

SDDM runs as its own user and cannot read the session's files, so the user stages and root publishes. Everything staged is untrusted: root runs only its own copy of the validator, never a file under the user's home, and checks the JPEG's structure without decoding it. A rejected staging leaves the previous login screen in place. See [`docs/adr/0001`](docs/adr/0001-login-screen-synced-by-root-path-unit.md) for why a validated sync instead of a sudoers rule.

### The staging

Anything can produce it, not only the dotfiles' `theme-update`. In `~/.local/state/theme/sddm/`, owned by the user and writable by no one else:

| File | Contents | Limit |
| --- | --- | --- |
| `background.jpg` | A baseline or progressive JPEG, 16x16 to 7680x4320 | 8 MiB |
| `theme.conf` | `[General]`, then `KEY=#rrggbb` for `background`, `surface`, `foreground`, `foreground_muted`, `accent`, `accent_alt`, `border_active`, `error` | 4 KiB |
| `checksum` | The sha256 of the two files above, written last | 1 KiB |

## Install

Needs `sddm`, `python` and systemd.

```sh
./install --dry-run    # shows the plan
sudo ./install         # asks before changing anything; safe to re-run
```

It installs:

- the SDDM theme `wallust` in `/usr/share/sddm/themes/wallust`;
- the validator in `/usr/local/libexec/wallust-sddm-sync`;
- `wallust-sddm-sync.path` and `.service` in `/etc/systemd/system`;
- the desktop's cursor in `/usr/share/icons`, using the dotfiles' `install-icons-and-cursor` (skipped when the dotfiles' theme config is not installed);
- `/etc/sddm.conf.d/20-theme.conf`, which selects the theme and cursor.

SDDM is not restarted, so the new login screen shows at the next logout. `sudo ./install --uninstall` removes all of it.

## Preview

```sh
./preview --out /tmp/login.png    # needs sddm-greeter-qt6; --size WxH, --theme DIR
```

Runs SDDM's greeter in test mode off screen, inside a private network namespace, and saves one frame. Nothing appears on the desktop.
