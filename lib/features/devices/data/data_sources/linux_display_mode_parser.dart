class LinuxDisplayModeParser {
  const LinuxDisplayModeParser();

  LinuxDisplayModeInfo parse(String output, String connectorName) {
    final lines = output.split('\n');
    final connectorLine = lines.indexWhere(
      (line) =>
          line.startsWith('$connectorName connected') ||
          line.startsWith('$connectorName connected '),
    );
    if (connectorLine < 0) return const LinuxDisplayModeInfo();

    final header = lines[connectorLine];
    final resolution = RegExp(r'\b(\d{3,5}x\d{3,5})[+-]\d+[+-]\d+')
        .firstMatch(header)
        ?.group(1);
    final physicalSizeMatch = RegExp(r'(\d+mm)\s+x\s+(\d+mm)')
        .firstMatch(header);
    final physicalSize = physicalSizeMatch == null
        ? null
        : '${physicalSizeMatch.group(1)} x ${physicalSizeMatch.group(2)}';
    String? refreshRate;
    if (resolution != null) {
      for (var index = connectorLine + 1; index < lines.length; index++) {
        final line = lines[index];
        if (line.trim().isEmpty || !line.startsWith(' ')) break;
        if (!line.trimLeft().startsWith(resolution)) continue;
        refreshRate = RegExp(r'(\d+(?:\.\d+)?)\*').firstMatch(line)?.group(1);
        break;
      }
    }
    return LinuxDisplayModeInfo(
      resolution: resolution,
      refreshRate: refreshRate == null ? null : '$refreshRate Hz',
      physicalSize: physicalSize,
    );
  }
}

class LinuxDisplayModeInfo {
  const LinuxDisplayModeInfo({
    this.resolution,
    this.refreshRate,
    this.physicalSize,
  });

  final String? resolution;
  final String? refreshRate;
  final String? physicalSize;
}
