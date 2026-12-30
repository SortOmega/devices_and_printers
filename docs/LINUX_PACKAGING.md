# Linux packaging

The GitHub Actions workflow in `.github/workflows/linux-packages.yml` builds
the Flutter Linux release bundle, then packages it as an AppImage and a
single-file Flatpak bundle. Both formats are GPG signed. On `vX.Y.Z` tags the
workflow creates or updates a GitHub Release with the packages and detached
signatures; a manual run uploads the same files as a workflow artifact.

## Configure GPG signing

Create a dedicated GPG signing key and add these repository Actions secrets:

- `GPG_PRIVATE_KEY`: ASCII-armored private key (for example, the output of
  `gpg --armor --export-secret-keys <KEY_ID>`).
- `GPG_PASSPHRASE`: passphrase for that key. Use an empty secret only if the
  key has no passphrase.
- `GPG_FINGERPRINT`: full fingerprint of the signing key.

Keep the private key and passphrase in GitHub Secrets, never in the repository.
Publish the matching public key separately so users can verify downloaded
signatures.

## Build and output

Push a version tag such as `v1.2.3` to build and publish a release, or run
**Actions → Linux packages → Run workflow** to build the current `pubspec.yaml`
version without publishing a release.

The downloaded artifact and GitHub Release use separate directories:

- `AppImage/DevicesAndPrinters-<version>-x86_64.AppImage`, its `.asc`
  detached signature, and `DevicesAndPrinters-<version>-x86_64.AppImage.zsync`
  update metadata.
- `Flatpak/com.sortomega.DevicesAndPrinters-<version>-x86_64.flatpak` and its
  `.asc` detached signature. The Flatpak bundle is also GPG signed internally.

The `.asc` files are ASCII-armored, detached GPG signatures. They are not
packages; verify one against its matching file with `gpg --verify` to confirm
that it was signed by the expected key and has not changed. The AppImage
embeds update information that points AppImageUpdate to the latest GitHub
release for `SortOmega/devices_and_printers`. Its `.zsync` sidecar is generated
separately from the finished image; it lets zsync reuse matching blocks from an
older AppImage instead of downloading the entire file again. The generated
AppImage keeps the conventional `.AppImage` extension.

To verify a detached signature, import the published public key and run:

```bash
gpg --verify DevicesAndPrinters-<version>-x86_64.AppImage.asc \
  DevicesAndPrinters-<version>-x86_64.AppImage
gpg --verify com.sortomega.DevicesAndPrinters-<version>-x86_64.flatpak.asc \
  com.sortomega.DevicesAndPrinters-<version>-x86_64.flatpak
```

The Flatpak manifest grants desktop display, network, CUPS, audio, and BlueZ
access for the current device discovery implementation. These are static
Flatpak permissions declared in `packaging/linux/flatpak/manifest.yml`; the
AppStream metainfo file does not grant sandbox permissions. PulseAudio access
includes audio input. USB metadata is read from sysfs; raw USB access is not
granted. If raw USB access becomes necessary, prefer integrating the USB portal
instead of exposing every USB device directly.

The Flatpak build includes the CUPS `lpstat` client and matching `libcups`
library from pinned CUPS 2.4.21 sources, plus the BlueZ 5.88 `bluetoothctl`
client; it does not include their host daemons. The build also includes
`lsusb` (usbutils 020), `dbus-monitor` (D-Bus 1.16.6), and `xrandr` (1.5.4).
`pactl` is already provided by the pinned `org.freedesktop.Platform//25.08`
runtime. The build checks that the bundled commands are available. `udevadm`
is not bundled; device-change monitoring may therefore be unavailable in
Flatpak, while periodic device refresh continues to provide a fallback. The
network scanner reads the Linux route table directly instead of requiring the
runtime to provide `ip`. The AppImage runs outside the Flatpak sandbox.

## Updating bundled modules

The Flatpak modules pin upstream versions and SHA-256 hashes. Whenever an
upstream module release is published, review it for inclusion with the next
app release and keep security fixes current. Prefer an upstream LTS release
when one is available; otherwise use a current, supported stable release that
builds against the selected Flatpak SDK and runtime. Update the source URL,
hash, and documented version together, then verify the module builds and its
command works in the target runtime. Runtime-provided tools such as `pactl`
are updated through the Flatpak runtime version rather than as bundled
modules.

The Flatpak package preserves the AppStream screenshot entries so software
centers can display previews. AppStream requires screenshot images to use
public HTTP/HTTPS URLs; keep the referenced images accessible at those URLs.
The Flatpak build sets `AS_VALIDATE_NONET=1` for AppStream composition so a
temporary network lookup failure does not block packaging or remove those
preview URLs from the generated metadata.
