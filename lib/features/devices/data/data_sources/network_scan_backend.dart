abstract interface class NetworkScanBackend {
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
