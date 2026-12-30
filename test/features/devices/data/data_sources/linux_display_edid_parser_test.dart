import 'package:devices_and_printers/features/devices/data/data_sources/linux_display_edid_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = LinuxDisplayEdidParser();

  test('decodes manufacturer, model, product code, and serial number', () {
    final result = parser.parse(_validEdid('Model Display'));

    expect(result.manufacturer, 'SAM');
    expect(result.modelName, 'Model Display');
    expect(result.productCode, '0x1234');
    expect(result.serialNumber, '305419896');
  });

  test('returns empty metadata for missing or invalid EDID data', () {
    expect(parser.parse(null).manufacturer, isNull);
    expect(parser.parse([0, 1, 2]).modelName, isNull);
    expect(parser.parse(List<int>.filled(128, 0)).productCode, isNull);
  });

  test('does not expose an EDID placeholder serial number', () {
    final bytes = _validEdid('Monitor');
    bytes.fillRange(12, 16, 0);

    expect(parser.parse(bytes).serialNumber, isNull);
  });
}

List<int> _validEdid(String modelName) {
  final bytes = List<int>.filled(128, 0);
  const header = [0x00, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00];
  bytes.setRange(0, header.length, header);
  bytes[8] = 0x4c;
  bytes[9] = 0x2d;
  bytes[10] = 0x34;
  bytes[11] = 0x12;
  bytes[12] = 0x78;
  bytes[13] = 0x56;
  bytes[14] = 0x34;
  bytes[15] = 0x12;
  const descriptorOffset = 54;
  bytes[descriptorOffset + 3] = 0xfc;
  final nameBytes = modelName.codeUnits.take(13).toList();
  bytes.setRange(
    descriptorOffset + 5,
    descriptorOffset + 5 + nameBytes.length,
    nameBytes,
  );
  return bytes;
}
