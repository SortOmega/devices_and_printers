import 'dart:async';

import '../data_sources/system_command_runner.dart';
import '../data_sources/bluetooth_device_parser.dart';
import '../data_sources/device_cache.dart';
import '../data_sources/device_name_classifier.dart';
import '../data_sources/linux_display_discovery.dart';
import '../data_sources/linux_usb_port_discovery.dart';
import '../../domain/models/device.dart';
import '../../domain/repositories/device_repository.dart';

typedef _SystemCommandResults = ({
  CommandResult printers,
  CommandResult usbDevices,
  CommandResult bluetoothDevices,
  CommandResult connectedBluetoothDevices,
  CommandResult audioSinks,
  CommandResult audioSources,
  CommandResult displays,
});

class SystemDeviceRepository implements DeviceRepository {
  SystemDeviceRepository({
    SystemCommandRunner? commandRunner,
    LinuxUsbPortDiscovery? usbPortDiscovery,
    this._displayDiscovery,
    this.cache,
  }) : _commandRunner = commandRunner ?? ProcessSystemCommandRunner(),
       _usbPortDiscovery = usbPortDiscovery ?? LinuxUsbPortDiscovery();

  final SystemCommandRunner _commandRunner;
  final LinuxUsbPortDiscovery _usbPortDiscovery;
  final _bluetoothParser = const BluetoothDeviceParser();
  final _deviceNameClassifier = const DeviceNameClassifier();
  final LinuxDisplayDiscovery? _displayDiscovery;
  final DeviceCache? cache;

  @override
  Future<List<Device>> getDevices() async {
    final results = await _readSystemCommandResults();
    final printerDescriptions = await _getPrinterDescriptions(
      results.printers.stdout,
    );
    final bluetoothInfo = await _getBluetoothInfo(
      results.bluetoothDevices.stdout,
    );
    final discoveredDevices = await _discoverDevices(
      results,
      printerDescriptions,
      bluetoothInfo,
    );
    final devices = _bluetoothParser.mergeEquivalentDevices(discoveredDevices);
    if (cache != null) {
      unawaited(cache!.save(devices));
    }
    return devices;
  }

  Future<_SystemCommandResults> _readSystemCommandResults() async {
    final results = await Future.wait([
      _commandRunner.run('lpstat', ['-p', '-v']),
      _commandRunner.run('lsusb', const []),
      _commandRunner.run('bluetoothctl', ['devices']),
      _commandRunner.run('bluetoothctl', ['devices', 'Connected']),
      _commandRunner.run('pactl', ['list', 'sinks']),
      _commandRunner.run('pactl', ['list', 'sources']),
      _commandRunner.run('xrandr', ['--current', '--query']),
    ]);

    return (
      printers: results[0],
      usbDevices: results[1],
      bluetoothDevices: results[2],
      connectedBluetoothDevices: results[3],
      audioSinks: results[4],
      audioSources: results[5],
      displays: results[6],
    );
  }

  Future<Map<String, String>> _getBluetoothInfo(String output) async {
    final bluetoothAddresses = _bluetoothParser.addresses(output);
    final bluetoothInfoResults = await Future.wait([
      for (final address in bluetoothAddresses)
        _commandRunner.run('bluetoothctl', ['info', address]),
    ]);
    return <String, String>{
      for (var index = 0; index < bluetoothAddresses.length; index++)
        bluetoothAddresses[index]: bluetoothInfoResults[index].stdout,
    };
  }

  Future<List<Device>> _discoverDevices(
    _SystemCommandResults results,
    Map<String, String> printerDescriptions,
    Map<String, String> bluetoothInfo,
  ) async {
    final printers = _parsePrinters(
      results.printers.stdout,
      printerDescriptions,
    );
    final usbPortPaths = await _usbPortDiscovery.discover();
    final displayDiscovery = _displayDiscovery;
    return [
      ...printers,
      ..._parseUsbDevices(results.usbDevices.stdout, printers, usbPortPaths),
      ..._bluetoothParser.parse(
        results.bluetoothDevices.stdout,
        results.connectedBluetoothDevices.stdout,
        bluetoothInfo,
      ),
      ..._parseAudioDevices(
        results.audioSinks.stdout,
        results.audioSources.stdout,
      ),
      if (displayDiscovery != null)
        ...await displayDiscovery.discover(
          xrandrOutput: results.displays.stdout,
          audioSinksOutput: results.audioSinks.stdout,
        ),
    ];
  }

  Future<Map<String, String>> _getPrinterDescriptions(
    String lpstatOutput,
  ) async {
    final queueNames = lpstatOutput
        .split('\n')
        .map(
          (line) =>
              RegExp(r'^printer\s+(\S+)').firstMatch(line.trim())?.group(1),
        )
        .whereType<String>()
        .toSet();
    if (queueNames.isEmpty) return const {};

    final statusResults = await Future.wait([
      for (final queueName in queueNames)
        _commandRunner.run('lpstat', ['-l', '-p', queueName]),
    ]);
    final descriptions = <String, String>{};
    for (var index = 0; index < queueNames.length; index++) {
      final queueName = queueNames.elementAt(index);
      final descriptionMatch = RegExp(
        r'^\s*Description:\s*(.*)$',
        multiLine: true,
        caseSensitive: false,
      ).firstMatch(statusResults[index].stdout);
      final description = descriptionMatch?.group(1)?.trim();
      if (description != null && description.isNotEmpty) {
        descriptions[queueName] = description;
      }
    }
    return descriptions;
  }

  List<Device> _parsePrinters(
    String output,
    Map<String, String> configuredDescriptions,
  ) {
    final devices = <Device>[];
    final printerPattern = RegExp(r'^printer\s+(\S+)\s+(.+)$');
    final connectionPattern = RegExp(r'^device for\s+(\S+):\s+(\S+)$');
    final connections = <String, String>{};
    final printers = <String, String>{};

    for (final line in output.split('\n')) {
      final connection = connectionPattern.firstMatch(line.trim());
      if (connection != null) {
        connections[connection.group(1)!] = connection.group(2)!;
        continue;
      }

      final printer = printerPattern.firstMatch(line.trim());
      if (printer != null) {
        final printerName = printer.group(1)!;
        printers[printerName] = printer.group(2)!;
      }
    }

    for (final entry in printers.entries) {
      final queueName = entry.key;
      final statusDescription = entry.value;
      final uri = connections[queueName];
      final configuredDescription = configuredDescriptions[queueName]?.trim();
      final name =
          configuredDescription == null || configuredDescription.isEmpty
          ? queueName
          : configuredDescription;
      devices.add(
        Device(
          id: 'printer:$queueName',
          name: name,
          type:
              queueName.toLowerCase().contains('plot') ||
                  name.toLowerCase().contains('plot')
              ? DeviceType.plotter
              : DeviceType.printer,
          connection: _printerConnection(uri),
          status: statusDescription.contains('disabled')
              ? DeviceStatus.inactive
              : DeviceStatus.active,
          details: uri ?? statusDescription,
          connectionPort: uri == null ? null : _connectionPort(uri),
          vendor: _vendorFromUri(uri),
          additionalDetails: {
            'queueName': queueName,
            if (configuredDescription != null &&
                configuredDescription.isNotEmpty)
              'description': configuredDescription,
          },
        ),
      );
    }
    return devices;
  }

  List<Device> _parseUsbDevices(
    String output,
    List<Device> printers,
    Map<String, String> usbPortPaths,
  ) {
    final devices = <Device>[];
    for (final line in output.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final name = trimmed.replaceFirst(
        RegExp(r'^Bus\s+\S+\s+Device\s+\S+:\s+ID\s+\S+\s+\S+\s+'),
        '',
      );
      if (_isUsbInfrastructure(name) || _isBluetoothController(name)) {
        continue;
      }
      final type =
          _deviceNameClassifier.classify(name) ??
          _configuredUsbPrinterType(name, printers) ??
          DeviceType.unknown;
      if (type != DeviceType.unknown &&
          _configuredUsbPrinterType(name, printers) != null) {
        continue;
      }
      final isIntegratedCamera =
          type == DeviceType.camera &&
          _deviceNameClassifier.isIntegratedCamera(name);
      final address = _usbAddress(trimmed);
      final usbPortPath = address == null ? null : usbPortPaths[address];
      devices.add(
        Device(
          id: 'usb:${trimmed.hashCode}',
          name: name,
          type: type,
          connection: isIntegratedCamera
              ? DeviceConnection.integrated
              : DeviceConnection.usb,
          status: DeviceStatus.active,
          details: trimmed,
          vendor: _usbVendor(trimmed),
          connectionPort: usbPortPath ?? _usbLocation(trimmed),
          additionalDetails: {'usbPortPath': ?usbPortPath},
        ),
      );
    }
    return devices;
  }

  DeviceType? _configuredUsbPrinterType(String usbName, List<Device> printers) {
    final normalizedUsbName = usbName.toLowerCase();
    for (final printer in printers) {
      if (printer.connection != DeviceConnection.usb ||
          printer.details == null) {
        continue;
      }
      final uriTokens = printer.details!
          .replaceFirst(RegExp(r'^usb://'), '')
          .split(RegExp(r'[/?:=&\s]+'))
          .where((token) => token.length >= 3)
          .map((token) => token.toLowerCase());
      if (uriTokens.any(normalizedUsbName.contains)) {
        return printer.name.toLowerCase().contains('plot')
            ? DeviceType.plotter
            : DeviceType.printer;
      }
    }

    return null;
  }

  bool _isUsbInfrastructure(String name) {
    final normalizedName = name.toLowerCase();
    return _containsAny(normalizedName, [
      'hub',
      'root hub',
      'host controller',
      'linux foundation',
      'xhci',
      'ehci',
      'ohci',
      'uhci',
    ]);
  }

  bool _isBluetoothController(String name) {
    final normalizedName = name.toLowerCase();
    return _containsAny(normalizedName, [
      'bluetooth adapter',
      'bluetooth controller',
      'bluetooth radio',
      'wireless bluetooth',
      'ax201 bluetooth',
      'intel bluetooth',
      'realtek bluetooth',
      'broadcom bluetooth',
      'mediatek bluetooth',
      'qualcomm bluetooth',
    ]);
  }

  List<Device> _parseAudioDevices(String sinksOutput, String sourcesOutput) {
    final components = [
      ..._parseAudioPorts(
        sinksOutput,
        sectionPattern: RegExp(r'^Sink #'),
        deviceType: DeviceType.headset,
        portPattern: RegExp(
          r'\[Out\]\s+(Headphones|Headset)\b',
          caseSensitive: false,
        ),
        excludedNamePattern: RegExp(r'\.monitor\b', caseSensitive: false),
      ),
      ..._parseAudioPorts(
        sourcesOutput,
        sectionPattern: RegExp(r'^Source #'),
        deviceType: DeviceType.microphone,
        portPattern: RegExp(
          r'\[In\]\s+(Headset|Headset Microphone|Microphone|Mic)\b',
          caseSensitive: false,
        ),
        excludedNamePattern: RegExp(r'\.monitor\b', caseSensitive: false),
      ),
    ];
    final groups = <String, List<Device>>{};
    for (final component in components) {
      groups.putIfAbsent(_audioGroupKey(component.id), () => []).add(component);
    }

    return [for (final group in groups.values) _combineAudioDevices(group)];
  }

  String _audioGroupKey(String id) {
    final name = id.replaceFirst('audio:', '').toLowerCase();
    final isHeadsetPath =
        name.contains('headphone') || name.contains('headset');
    final normalized = name
        .replaceAll(RegExp(r'^alsa_(output|input)\.'), '')
        .replaceAll(RegExp(r'_(sink|source)$'), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
    final withoutRole = normalized
        .replaceAll(RegExp(r'\b(headphones?|headset|microphone|mic)\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return isHeadsetPath ? withoutRole : '$withoutRole audio';
  }

  Device _combineAudioDevices(List<Device> devices) {
    if (devices.length == 1) {
      return devices.single.copyWith(
        components: [devices.single.toComponent()],
      );
    }
    final hasMicrophone = devices.any(
      (device) => device.type == DeviceType.microphone,
    );
    final first = devices.first;
    return Device(
      id: 'audio-group:${_audioGroupKey(first.id)}',
      name: first.name,
      type: hasMicrophone ? DeviceType.headset : first.type,
      connection: first.connection,
      status: devices.any((device) => device.status == DeviceStatus.active)
          ? DeviceStatus.active
          : DeviceStatus.disconnected,
      components: devices.map((device) => device.toComponent()).toList(),
    );
  }

  List<Device> _parseAudioPorts(
    String output, {
    required RegExp sectionPattern,
    required DeviceType deviceType,
    required RegExp portPattern,
    required RegExp excludedNamePattern,
  }) {
    final devices = <Device>[];
    final sections = output.split('\n');
    var section = <String>[];

    void addSection() {
      if (section.isEmpty) {
        return;
      }
      final name = _audioField(section, 'Name');
      final description = _audioField(section, 'Description');
      final availablePort = section.where(
        (line) =>
            line.contains('available') &&
            portPattern.hasMatch(line) &&
            !line.contains('not available'),
      );
      if (name == null ||
          description == null ||
          excludedNamePattern.hasMatch(name) ||
          availablePort.isEmpty) {
        return;
      }

      final portLine = availablePort.first;
      final portName = portPattern.firstMatch(portLine)?.group(1);
      devices.add(
        Device(
          id: 'audio:$name',
          name: description,
          type: deviceType,
          connection: DeviceConnection.audioJack,
          status: DeviceStatus.active,
          details: portName ?? portLine.trim(),
          connectionPort: portName,
        ),
      );
    }

    for (final line in sections) {
      if (sectionPattern.hasMatch(line)) {
        addSection();
        section = [line];
      } else if (section.isNotEmpty) {
        section.add(line);
      }
    }

    addSection();
    return devices;
  }

  String? _audioField(List<String> section, String field) {
    final prefix = RegExp('^\\s*$field:\\s*(.+)\$');
    for (final line in section) {
      final match = prefix.firstMatch(line);
      if (match != null) {
        return match.group(1);
      }
    }
    return null;
  }

  bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }

  DeviceConnection _printerConnection(String? uri) {
    if (uri == null) return DeviceConnection.unknown;
    if (uri.startsWith('usb:')) return DeviceConnection.usb;
    if (uri.startsWith('ipp:') || uri.startsWith('http:')) {
      return DeviceConnection.network;
    }
    return DeviceConnection.local;
  }

  String? _connectionPort(String uri) {
    final scheme = uri.split(':').first;
    return scheme.isEmpty ? null : scheme.toUpperCase();
  }

  String? _vendorFromUri(String? uri) {
    if (uri == null) return null;
    final value = uri.replaceFirst(RegExp(r'^[a-z]+://'), '');
    final vendor = value.split(RegExp(r'[/?:]')).first.trim();
    return vendor.isEmpty ? null : vendor;
  }

  String? _usbVendor(String line) {
    final match = RegExp(r'\bID\s+\S+\s+(.+)$').firstMatch(line);
    final name = match?.group(1)?.trim();
    if (name == null || name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }

  String? _usbLocation(String line) {
    final match = RegExp(r'^(Bus\s+\S+\s+Device\s+\S+:?)').firstMatch(line);
    return match?.group(1)?.replaceAll(':', '');
  }

  String? _usbAddress(String line) {
    final match = RegExp(r'^Bus\s+(\d+)\s+Device\s+(\d+):').firstMatch(line);
    if (match == null) return null;
    return '${int.parse(match.group(1)!)}:${int.parse(match.group(2)!)}';
  }
}
