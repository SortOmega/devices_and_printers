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

The Flatpak manifest grants normal desktop display and network access. Flatpak
sandboxing can limit this app's host-device discovery because it relies on
system commands and host services; the AppImage runs outside that sandbox.

The Flatpak package preserves the AppStream screenshot entries so software
centers can display previews. AppStream requires screenshot images to use
public HTTP/HTTPS URLs; keep the referenced images accessible at those URLs.
The Flatpak build sets `AS_VALIDATE_NONET=1` for AppStream composition so a
temporary network lookup failure does not block packaging or remove those
preview URLs from the generated metadata.
