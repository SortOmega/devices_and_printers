import 'dart:async';
import 'dart:convert';
import 'dart:io';

abstract interface class LocalDeviceChangeMonitor {
  Stream<void> get changes;

  void start();

  Future<void> dispose();
}

class LinuxDeviceChangeMonitor implements LocalDeviceChangeMonitor {
  LinuxDeviceChangeMonitor({
    Stream<String>? udevOutput,
    Stream<String>? audioOutput,
    Stream<String>? bluetoothOutput,
    void Function(String source, Object error)? onUnavailable,
  }) : _sources = [
         _DeviceEventSource(
           'udev',
           udevOutput ??
               _watchCommand('udevadm', [
                 'monitor',
                 '--udev',
                 '--property',
                 '--subsystem-match=usb',
                 '--subsystem-match=drm',
               ]),
           (line) => line.startsWith('UDEV ') || line.startsWith('KERNEL '),
         ),
         _DeviceEventSource(
           'audio',
           audioOutput ?? _watchCommand('pactl', ['subscribe']),
           (line) =>
               line.startsWith("Event '") &&
               (line.contains('sink') ||
                   line.contains('source') ||
                   line.contains('card')),
         ),
         _DeviceEventSource(
           'bluetooth',
           bluetoothOutput ??
               _watchCommand('dbus-monitor', [
                 '--system',
                 "type='signal',sender='org.bluez'",
               ]),
           (line) =>
               line.contains('member=PropertiesChanged') ||
               line.contains('member=InterfacesAdded') ||
               line.contains('member=InterfacesRemoved'),
         ),
       ],
       _onUnavailable = onUnavailable ?? _reportUnavailable;

  final List<_DeviceEventSource> _sources;
  final void Function(String source, Object error) _onUnavailable;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<StreamSubscription<String>> _subscriptions = [];
  bool _started = false;
  bool _disposed = false;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void start() {
    if (_started || _disposed) return;
    _started = true;
    for (final source in _sources) {
      _subscriptions.add(
        source.output.listen(
          (line) {
            if (source.isRelevant(line)) {
              _changes.add(null);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            _onUnavailable(source.name, error);
          },
        ),
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _changes.close();
  }
}

class _DeviceEventSource {
  const _DeviceEventSource(this.name, this.output, this.isRelevant);

  final String name;
  final Stream<String> output;
  final bool Function(String line) isRelevant;
}

Stream<String> _watchCommand(String command, List<String> arguments) async* {
  final process = await Process.start(command, arguments);
  unawaited(process.stderr.drain<void>());
  try {
    yield* process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    final exitCode = await process.exitCode;
    throw ProcessException(
      command,
      arguments,
      'Event monitor exited with code $exitCode.',
      exitCode,
    );
  } finally {
    process.kill();
  }
}

void _reportUnavailable(String source, Object error) {
  stderr.writeln('Local device event monitor "$source" unavailable: $error');
}
