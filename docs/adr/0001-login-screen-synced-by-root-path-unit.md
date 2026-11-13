# The login screen is fed through a validated, root-owned sync, not by granting the user root

SDDM runs as its own user and cannot read the session's config, so post-phase work stages a blurred wallpaper and a colour file in user state, and a system path unit validates (size, image type, colour format) and copies them into a root-owned location the greeter reads. A NOPASSWD sudoers rule would have been simpler but opens a root path from the session; manual sync would let the login screen drift from the desktop.

## Consequences

- The trust boundary is the staging dir `~/.local/state/theme/sddm/`: everything in it is untrusted. Root runs only its own copy of the validator (`/usr/local/libexec/wallust-sddm-sync`), never a file under the user's home, and never decodes the image: it walks the JPEG's marker structure for type and size and copies the bytes; the greeter (user `sddm`) is the only decoder. The colours are re-written from parsed values, never copied as text.
- What the greeter reads is an immutable generation in `/var/lib/sddm-theme/` behind an atomically switched `current` link, so a rejected or half-written staging can never show; the previous login screen stays.
- The one sudo step is `./install`; its `--uninstall` is the way back.
