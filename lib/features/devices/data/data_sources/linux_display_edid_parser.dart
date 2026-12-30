class LinuxDisplayEdidParser {
  const LinuxDisplayEdidParser();

  LinuxDisplayEdidInfo parse(List<int>? bytes) {
    const header = [0x00, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00];
    if (bytes == null || bytes.length < 128 || !_startsWith(bytes, header)) {
      return const LinuxDisplayEdidInfo();
    }

    final manufacturerCode = (bytes[8] << 8) | bytes[9];
    final manufacturer = String.fromCharCodes([
      ((manufacturerCode >> 10) & 0x1f) + 64,
      ((manufacturerCode >> 5) & 0x1f) + 64,
      (manufacturerCode & 0x1f) + 64,
    ]);
    final productCode = bytes[10] | (bytes[11] << 8);
    final serial =
        bytes[12] | (bytes[13] << 8) | (bytes[14] << 16) | (bytes[15] << 24);
    return LinuxDisplayEdidInfo(
      manufacturer: manufacturer,
      modelName: _descriptorText(bytes, 0xfc),
      productCode: '0x${productCode.toRadixString(16).padLeft(4, '0')}',
      serialNumber: serial == 0 || serial == 0xffffffff
          ? null
          : serial.toString(),
    );
  }

  String? _descriptorText(List<int> edid, int descriptorType) {
    for (var offset = 54; offset + 18 <= 126; offset += 18) {
      if (edid[offset] != 0 ||
          edid[offset + 1] != 0 ||
          edid[offset + 2] != 0 ||
          edid[offset + 3] != descriptorType ||
          edid[offset + 4] != 0) {
        continue;
      }
      final text = String.fromCharCodes(edid.sublist(offset + 5, offset + 18))
          .replaceAll(RegExp(r'[\x00-\x1f]'), '')
          .trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  bool _startsWith(List<int> value, List<int> prefix) {
    for (var index = 0; index < prefix.length; index++) {
      if (value[index] != prefix[index]) return false;
    }
    return true;
  }
}

class LinuxDisplayEdidInfo {
  const LinuxDisplayEdidInfo({
    this.manufacturer,
    this.modelName,
    this.productCode,
    this.serialNumber,
  });

  final String? manufacturer;
  final String? modelName;
  final String? productCode;
  final String? serialNumber;
}
