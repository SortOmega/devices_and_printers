<div align="center">
  <img height="256px" src="/lib/assets/favicon/favicon.png" alt="App Icon"/>
</div>

# Devices and Printers

Devices and Printers is a Flutter desktop application for Linux that
centralizes the discovery and management of interactive peripherals connected
to a computer. It is inspired by the Windows Control Panel experience and aims
to make devices and printers easy to find, classify, inspect, and configure
from one place.

## Current Features

The first implementation queries the Linux system and displays:

- CUPS printers reported by `lpstat`.
  Printers and plotters use CUPS `Description` as their visible name when it
  contains text; otherwise they fall back to the CUPS queue name.
- USB-connected devices reported by `lsusb`, classified as monitors,
  keyboards, mice, headsets, phones, cameras, storage, printers, plotters, or
  unknown devices. Generic and unsupported entries remain visible as unknown
  devices instead of disappearing.
- Known Bluetooth devices reported by `bluetoothctl`, including devices that
  are currently disconnected.
- Bluetooth peripherals are classified by their real device type (headsets,
  microphones, speakers, keyboards, mice, phones, cameras, consoles, and
  others). Bluetooth devices show a small Bluetooth badge even when saved and
  disconnected; the badge is hidden for devices active exclusively through
  another connection. Matching Bluetooth and USB/audio identities are grouped
  as one physical device when their names match safely.
- Headphones and jack microphones reported by PipeWire/PulseAudio through
  `pactl`, using only physically available audio ports and excluding internal
  digital microphones and monitor sources.
- Connected monitors and HDMI televisions discovered from Linux DRM/sysfs and
  identified with EDID. The details panel includes the connector, manufacturer,
  model, supported and active resolutions, refresh rate, physical size, product
  code, and serial number when available. Generic display names are classified
  as monitors; only explicit TV/Smart TV model signals classify a television,
  so HDMI alone is not treated as proof that a display is a TV. Integrated
  eDP/LVDS/DSI displays are identified as integrated rather than HDMI, and
  their actual connector name is shown in the details panel. DisplayPort
  connectors are classified separately. An available HDMI/DisplayPort audio
  sink is shown as a speaker component when it can be associated unambiguously
  with the single connected HDMI display.
- Built-in Bluetooth adapters and controllers are excluded because they are
  system infrastructure, not user-interactable peripherals.
- System-configured printers and devices known to the operating system.
- Device categories based on the actual device instead of the transport
  protocol.
- Connection information such as USB, Bluetooth, network, local, or unknown.
- Network scanning distinguishes printing services from web-only hosts. Hosts
  matching the default gateway or router/access-point fingerprints are shown
  as routers; other responsive hosts are shown as network devices instead of
  being incorrectly labeled as printers. The panel retains the detected
  classification and confidence.
- Operational status: active, inactive, or disconnected.
- Local devices are monitored every second after the initial load. The
  application refreshes the system-backed local list only when its data
  changes, so connected, disconnected, and status changes appear quickly
  without rebuilding the UI unnecessarily. Network scanning remains an
  independent operation.
- Selecting a device opens a responsive details panel. It shows the device
  icon, name, provider when available, ID, type, status, connection, port,
  source details, and other detected attributes. On compact screens it uses
  the full screen; on desktop it appears on the right.
- The contextual devices header adapts to narrow screens: filters stack in
  compact fields, primary actions share available width, and secondary actions
  remain accessible without horizontal overflow. The main navigation can also
  scroll horizontally on small mobile screens.
- The details panel includes localized `Info` and `Config` tabs. Configuration
  is intentionally marked as work in progress for now.
- Network discovery can be refreshed independently from the toolbar and
  canceled while running. Existing network devices remain visible during the
  refresh and are replaced only when the new scan completes. Automatic network
  discovery can be enabled in Settings and then runs at startup and every
  minute.
- Physical devices can aggregate multiple detected capabilities into one list
  entry. For example, a headset with audio output and microphone is listed
  once, while both components and their individual data remain visible in the
  `Info` panel.
- Each component in the `Info` panel can be expanded to inspect its technical
  identity, type, status, connection, provider, port, source details, and
  additional attributes. Component IDs are preserved for future configuration
  selection.
- USB printers and plotters can be displayed even when no CUPS driver is
  configured, with their device identity marked as active or unknown.
- Refresh through the toolbar or pull-to-refresh gesture.
- Light and dark themes that follow the operating-system preference.
- The About page credits SortOmega, links to the project repository, and
  identifies the GNU GPL v2.0 license.
- Startup renders the cached local device list immediately, before system
  commands finish; the cache is refreshed in the background and network
  discovery starts independently after the first interface frame.
- Single-instance behavior: launching the application again exits without
  creating a second window or application process.

The Linux commands are treated as system integrations. If an optional command
is unavailable, the application continues displaying devices returned by the
other available integrations.

## Project Direction

Planned capabilities include adding devices and printers, editing device
settings, opening system configuration tools, managing printer queues,
tracking availability, and distinguishing recognized devices from devices
added by the user.

The project follows MVVM and feature-oriented architecture. See:

- [Architecture](docs/ARCHITECTURE.md)
- [Internationalization](docs/I18N.md)
- [Testing](docs/TESTS.md)

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter build linux
```

The application requires a Linux desktop environment and uses the native
window-manager decorations provided by GTK and the desktop environment.
The Linux runner registers a unique application ID so only one instance can
remain active at a time.

For automated, GPG-signed AppImage and Flatpak builds, see
[Linux packaging](docs/LINUX_PACKAGING.md).
