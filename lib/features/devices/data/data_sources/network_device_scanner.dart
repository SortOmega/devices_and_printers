import 'network_device_classifier.dart';
import 'socket_network_scan_backend.dart';
import 'system_command_runner.dart';
import '../../domain/models/device.dart';

abstract interface class NetworkDeviceScanner {
  Future<List<Device>> scan();
}

class SocketNetworkDeviceScanner implements NetworkDeviceScanner {
  SocketNetworkDeviceScanner({
    this.ports = const [631, 9100, 515, 80, 443],
    this.timeout = const Duration(milliseconds: 350),
    SystemCommandRunner? commandRunner,
    NetworkScanBackend? backend,
  }) : _backend =
           backend ?? NetworkScanBackend.socket(commandRunner: commandRunner);

  final List<int> ports;
  final Duration timeout;
  final NetworkScanBackend _backend;

  @override
  Future<List<Device>> scan() async {
    final hosts = await _backend.localIpv4Hosts();
    final gateway = await _backend.defaultGateway();
    final devices = <Device>[];
    for (var start = 0; start < hosts.length; start += 32) {
      final batch = hosts.skip(start).take(32);
      final batchDevices = await Future.wait(
        batch.map((host) => _scanHost(host, gateway)),
      );
      devices.addAll(batchDevices.whereType<Device>());
    }
    return devices;
  }

  Future<Device?> _scanHost(String host, String? gateway) async {
    final observation = await _backend.inspectHost(
      host,
      ports: ports,
      timeout: timeout,
    );
    if (observation.openPorts.isEmpty) {
      return null;
    }

    final name = observation.name;
    final identity = name == host ? host : name;
    final classification = classifyNetworkDevice(
      identity: identity,
      openPorts: observation.openPorts,
      gateway: gateway,
      host: host,
    );
    final additionalDetails = <String, String>{
      'classification': classification.type.name,
      'confidence': classification.confidence.name,
    };
    if (gateway != null) {
      additionalDetails['defaultGateway'] = gateway;
    }
    return Device(
      id: 'network:$host',
      name: identity,
      type: classification.type,
      connection: DeviceConnection.network,
      status: DeviceStatus.active,
      details: 'IP: $host; ports: ${observation.openPorts.join(', ')}',
      connectionPort: observation.openPorts.join(', '),
      vendor: name == host ? null : name.split(RegExp(r'[\s.-]')).first,
      additionalDetails: additionalDetails,
    );
  }
}
