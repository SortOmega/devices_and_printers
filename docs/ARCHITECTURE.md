# Architecture

## Overview

The application uses **MVVM (Model-View-ViewModel)** with feature-oriented
organization. The architecture separates presentation, application state,
business/data access, and reusable platform-independent services. New code
must preserve these boundaries.

## Layer Responsibilities

### Model

Models represent application data and domain concepts. They must not depend on
Flutter widgets or presentation concerns. Models should provide explicit,
typed data structures and serialization behavior where needed.

### View

Views are Flutter widgets and screens. They render state, forward user actions,
and display localized content and failures. Views must not contain repository
calls, persistence logic, or complex business rules.

### ViewModel

ViewModels own presentation state and coordinate user actions. They call
repositories and services through injected abstractions, expose loading,
success, and failure states, and notify the View when state changes. They must
be straightforward to unit test without rendering widgets.

### Data and Repositories

Data sources handle external systems such as HTTP, local storage, and platform
APIs. Repositories provide the boundary consumed by ViewModels and map
data-source errors to domain failures. Do not expose HTTP clients or storage
details directly to Views.

## Required Shared Structure

Shared code belongs under `lib/core/`:

```text
core/
├── constants/
│   ├── app_constants.dart      # Application name, version, and paths
│   └── storage_constants.dart  # Shared-preferences and storage keys
├── errors/
│   ├── exceptions.dart         # Custom exceptions
│   └── failures.dart           # Failures mapped to the UI
├── network/
│   ├── api_client.dart         # Base HTTP client (Dio, http, or equivalent)
│   └── interceptors/
│       └── auth_interceptor.dart
├── theme/
│   ├── app_theme.dart          # Global ThemeData
│   ├── colors.dart
│   └── text_styles.dart
├── utils/
│   ├── validators.dart
│   └── extensions.dart
└── di/
    └── service_locator.dart    # get_it or Riverpod overrides
```

Only add a shared utility when it is genuinely cross-feature. Feature-specific
code belongs inside its feature directory.

The global theme must use `ThemeMode.system` so the application follows the
operating system's light or dark preference. Keep shared colors, typography,
hover states, focus states, and surface defaults in `ThemeData`; do not set
widget colors directly unless that element intentionally requires a specific
visual treatment. An explicit widget style always takes precedence over the
inherited theme.

Device discovery must represent user-relevant devices rather than exposing
every low-level USB entry. USB is a transport detail; classify meaningful devices such as monitors,
keyboards, mice, headsets, microphones, phones, cameras, storage devices,
printers, and plotters by their system identity. Audio jacks must be discovered
through PipeWire/PulseAudio port availability, not only through the currently
selected audio profile. Exclude internal digital microphone sources, monitor
sources, and unavailable ports. Records that cannot be classified must
remain visible as `unknown` rather than being silently dropped, so a connected
device without a driver can still be identified and added later. USB hubs,
root hubs, and host-controller entries are transport infrastructure rather
than connected peripherals and must be excluded. Built-in Bluetooth adapters,
radios, and controllers, such as Intel AX201 Bluetooth, are also system
infrastructure and must be excluded. Only remote Bluetooth peripherals belong
in the device list. System-known printers and Bluetooth devices may remain
visible when disconnected so users can distinguish saved devices from active
devices.

Local device changes on Linux are monitored through udev events for USB/DRM,
PulseAudio/PipeWire events from `pactl subscribe`, and BlueZ signals from
`dbus-monitor`. Start monitoring after the initial local-device load and
debounce event bursts for 200 ms before refreshing. Event monitors are
best-effort: keep a 30-second local refresh as a fallback for missed events or
unavailable monitor commands. An event currently reconciles all local device
sources through the repository; it does not query only the source that emitted
the event. Keep network discovery independent: local refreshes preserve the
network-device subset, and pending local refreshes must run after an active
local refresh or network scan finishes.

Represent `Device` and `DeviceComponent` equality structurally so unchanged
discovery results do not notify the UI. Maintain a per-device listenable and
build device cards lazily in a sliver grid. Update an individual card when its
device data changes; rebuild list structure when devices are added or removed,
or when the active sort/group keys change. Preserve selection across transport
changes by matching the selected device against its own ID and component IDs,
not only the current primary transport's ID.

Reconcile a Bluetooth peripheral with another local transport only when there
is a shared hardware identifier or an exact model identity with compatible
device types. Prefer USB sysfs vendor/product IDs and serial numbers, and
BlueZ `Modalias` and device metadata; do not merge based on partial name
overlap. Require a unique match across the discovered candidates; when multiple
devices share the available identity, keep them separate. Keep one `Device`
entry and retain each transport's identifiers, status, port, and source
details in its `DeviceComponent`. Use stable USB IDs based on the serial number
when available, otherwise the sysfs port path; bus/device numbers are only a
fallback when sysfs identity is unavailable.

On Linux, connected displays are discovered from DRM/sysfs connector state and
EDID, with `xrandr` supplying active display-mode details when available.
Treat generic display identities as monitors; classify televisions and Smart
TVs only from explicit model-name signals, not from HDMI transport alone.
Classify eDP/LVDS/DSI as integrated connectors, HDMI as HDMI, and DP as
DisplayPort. Preserve the connector name as the device port. Display-specific
attributes belong in `additionalDetails`, while an unambiguously associated
HDMI audio output is represented as a speaker `DeviceComponent`.

## Feature Structure

Use a structure like this for feature work:

```text
features/
└── <feature_name>/
    ├── data/
    │   ├── data_sources/
    │   ├── models/
    │   └── repositories/
    ├── domain/
    │   ├── entities/
    │   ├── repositories/
    │   └── use_cases/
    └── presentation/
        ├── screens/
        ├── widgets/
        └── view_models/
```

Not every feature requires every directory. Keep the structure proportional to
the feature, but do not collapse unrelated responsibilities into one file.

## Dependency Direction

Dependencies should point inward:

```text
View -> ViewModel -> Domain repository abstraction
                         ^
Data repository implementation -> data sources
```

Presentation code may depend on domain abstractions and shared core services.
Data implementations may depend on domain contracts. Domain code must not
depend on Flutter widgets, concrete HTTP clients, or storage implementations.

## Dependency Injection

Register long-lived services and replaceable dependencies in
`lib/core/di/service_locator.dart` or the selected Riverpod provider
configuration. Constructor-inject dependencies into ViewModels, repositories,
and services. Tests must be able to substitute fakes without relying on a
global production registration.

## Linux Platform Integration

The Linux runner is responsible for platform-specific window setup. The
application must allow GTK and the desktop environment to provide native
window decorations for GNOME, KDE Plasma, and other Linux environments. Keep
platform code isolated under `linux/runner/` and avoid leaking GTK-specific
types into Dart application layers.
