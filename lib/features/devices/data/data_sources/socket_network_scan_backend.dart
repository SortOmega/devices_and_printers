import 'dart:async';
import 'dart:io';

import 'system_command_runner.dart';

abstract interface class NetworkScanBackend {
  factory NetworkScanBackend.socket({SystemCommandRunner? commandRunner}) {
    return _SocketNetworkScanBackend(
      commandRunner ?? ProcessSystemCommandRunner(),
    );
  }

  Future<List<String>> localIpv4Hosts();

  Future<String?> defaultGateway();

  Future<NetworkHostObservation> inspectHost(
    String host, {
    required List<int> ports,
    required Duration timeout,
  });
}

class NetworkHostObservation {
  const NetworkHostObservation({required this.name, required this.openPorts});

  final String name;
  final List<int> openPorts;
}

class _SocketNetworkScanBackend implements NetworkScanBackend {
  _SocketNetworkScanBackend(this._commandRunner);

  final SystemCommandRunner _commandRunner;

  Future<String?> _defaultGateway() async {
    final result = await _commandRunner.run('ip', ['route', 'show', 'default']);
    if (result.exitCode != 0) return null;
    final match = RegExp(r'\bvia\s+(\d{1,3}(?:\.\d{1,3}){3})\b')
        .firstMatch(result.stdout);
    return match?.group(1);
  }

  @override
  Future<String?> defaultGateway() => _defaultGateway();

  @override
  Future<List<String>> localIpv4Hosts() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      final hosts = <String>{};
      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          final octets = address.address.split('.');
          if (octets.length != 4) {
            continue;
          }
          final prefix = octets.take(3).join('.');
          for (var lastOctet = 1; lastOctet < 255; lastOctet++) {
            final host = '$prefix.$lastOctet';
            if (host != address.address) {
              hosts.add(host);
            }
          }
        }
      }
      return hosts.toList()..sort();
    } on SocketException {
      return const [];
    }
  }

  @override
  Future<NetworkHostObservation> inspectHost(
    String host, {
    required List<int> ports,
    required Duration timeout,
  }) async {
    final openPorts = await _openPorts(host, ports, timeout);
    final name = openPorts.isEmpty ? host : await _resolveName(host);
    return NetworkHostObservation(name: name, openPorts: openPorts);
  }

  Future<List<int>> _openPorts(
    String host,
    List<int> ports,
    Duration timeout,
  ) async {
    final results = await Future.wait(
      ports.map((port) async {
        try {
          final socket = await Socket.connect(host, port, timeout: timeout);
          socket.destroy();
          return port;
        } on SocketException {
          return null;
        } on TimeoutException {
          return null;
        }
      }),
    );
    return results.whereType<int>().toList()..sort();
  }

  Future<String> _resolveName(String host) async {
    try {
      final address = await InternetAddress(host).reverse();
      return address.host;
    } on SocketException {
      return host;
    }
  }
}
