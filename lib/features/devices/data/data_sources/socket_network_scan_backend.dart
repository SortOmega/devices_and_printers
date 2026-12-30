import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

abstract interface class NetworkScanBackend {
  factory NetworkScanBackend.socket({
    Future<String> Function()? readRouteTable,
  }) {
    return _SocketNetworkScanBackend(readRouteTable ?? _readLinuxRouteTable);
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
  _SocketNetworkScanBackend(this._readRouteTable);

  final Future<String> Function() _readRouteTable;

  Future<String?> _defaultGateway() async {
    try {
      final lines = (await _readRouteTable()).split('\n');
      for (final line in lines.skip(1)) {
        final fields = line.trim().split(RegExp(r'\s+'));
        if (fields.length < 4 ||
            fields[1] != '00000000' ||
            !RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(fields[2])) {
          continue;
        }
        final flags = int.tryParse(fields[3], radix: 16);
        final gateway = int.tryParse(fields[2], radix: 16);
        if (flags == null ||
            flags & 1 == 0 ||
            gateway == null ||
            gateway == 0) {
          continue;
        }
        final gatewayBytes = ByteData(4)..setUint32(0, gateway, Endian.host);
        return List.generate(4, gatewayBytes.getUint8).join('.');
      }
    } on FileSystemException {
      return null;
    }
    return null;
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

Future<String> _readLinuxRouteTable() => File('/proc/net/route').readAsString();
