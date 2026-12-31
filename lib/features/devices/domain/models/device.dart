enum DeviceType {
  printer,
  plotter,
  monitor,
  television,
  smartTv,
  headset,
  microphone,
  mouse,
  keyboard,
  phone,
  camera,
  storage,
  speaker,
  gameConsole,
  unknown,
  bluetooth,
  router,
  networkDevice,
}

enum DeviceConnection {
  usb,
  bluetooth,
  audioJack,
  hdmi,
  displayPort,
  integrated,
  network,
  local,
  unknown,
}

enum DeviceStatus { active, inactive, disconnected }

class DeviceComponent {
  const DeviceComponent({
    required this.id,
    required this.name,
    required this.type,
    required this.connection,
    required this.status,
    this.details,
    this.vendor,
    this.connectionPort,
    this.additionalDetails = const {},
  });

  final String id;
  final String name;
  final DeviceType type;
  final DeviceConnection connection;
  final DeviceStatus status;
  final String? details;
  final String? vendor;
  final String? connectionPort;
  final Map<String, String> additionalDetails;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DeviceComponent &&
            id == other.id &&
            name == other.name &&
            type == other.type &&
            connection == other.connection &&
            status == other.status &&
            details == other.details &&
            vendor == other.vendor &&
            connectionPort == other.connectionPort &&
            _mapsEqual(additionalDetails, other.additionalDetails);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    connection,
    status,
    details,
    vendor,
    connectionPort,
    _mapHashCode(additionalDetails),
  );
}

class Device {
  const Device({
    required this.id,
    required this.name,
    required this.type,
    required this.connection,
    required this.status,
    this.details,
    this.vendor,
    this.connectionPort,
    this.additionalDetails = const {},
    this.components = const [],
  });

  final String id;
  final String name;
  final DeviceType type;
  final DeviceConnection connection;
  final DeviceStatus status;
  final String? details;
  final String? vendor;
  final String? connectionPort;
  final Map<String, String> additionalDetails;
  final List<DeviceComponent> components;

  bool get isPrinter => type == DeviceType.printer;

  bool get isActive => status == DeviceStatus.active;

  bool get hasBluetoothConnection =>
      connection == DeviceConnection.bluetooth ||
      components.any(
        (component) => component.connection == DeviceConnection.bluetooth,
      );

  Set<String> get identityIds => {
    id,
    ...components.map((component) => component.id),
  };

  Device copyWith({List<DeviceComponent>? components}) {
    return Device(
      id: id,
      name: name,
      type: type,
      connection: connection,
      status: status,
      details: details,
      vendor: vendor,
      connectionPort: connectionPort,
      additionalDetails: additionalDetails,
      components: components ?? this.components,
    );
  }

  DeviceComponent toComponent() {
    return DeviceComponent(
      id: id,
      name: name,
      type: type,
      connection: connection,
      status: status,
      details: details,
      vendor: vendor,
      connectionPort: connectionPort,
      additionalDetails: additionalDetails,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Device &&
            id == other.id &&
            name == other.name &&
            type == other.type &&
            connection == other.connection &&
            status == other.status &&
            details == other.details &&
            vendor == other.vendor &&
            connectionPort == other.connectionPort &&
            _mapsEqual(additionalDetails, other.additionalDetails) &&
            _listsEqual(components, other.components);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    connection,
    status,
    details,
    vendor,
    connectionPort,
    _mapHashCode(additionalDetails),
    Object.hashAll(components),
  );
}

bool _mapsEqual(Map<String, String> first, Map<String, String> second) {
  if (identical(first, second)) return true;
  if (first.length != second.length) return false;
  for (final entry in first.entries) {
    if (second[entry.key] != entry.value) return false;
  }
  return true;
}

int _mapHashCode(Map<String, String> values) {
  return Object.hashAllUnordered(
    values.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}

bool _listsEqual<T>(List<T> first, List<T> second) {
  if (identical(first, second)) return true;
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}
