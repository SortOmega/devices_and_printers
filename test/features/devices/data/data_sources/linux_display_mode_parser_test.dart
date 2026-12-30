import 'package:devices_and_printers/features/devices/data/data_sources/linux_display_mode_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = LinuxDisplayModeParser();

  test('reads active resolution, refresh rate, and physical size', () {
    final result = parser.parse(
      'HDMI-A-1 connected 1920x1080+0+0 575mm x 323mm\n'
          '   1920x1080 59.96*+\n'
          '   1280x720 60.00\n',
      'HDMI-A-1',
    );

    expect(result.resolution, '1920x1080');
    expect(result.refreshRate, '59.96 Hz');
    expect(result.physicalSize, '575mm x 323mm');
  });

  test('returns empty mode details when the connector is absent', () {
    final result = parser.parse('DP-1 disconnected\n', 'HDMI-A-1');

    expect(result.resolution, isNull);
    expect(result.refreshRate, isNull);
    expect(result.physicalSize, isNull);
  });

  test('does not report a refresh rate when no mode is marked active', () {
    final result = parser.parse(
      'eDP-1 connected 1920x1080+0+0\n'
          '  1920x1080 60.00\n',
      'eDP-1',
    );

    expect(result.resolution, '1920x1080');
    expect(result.refreshRate, isNull);
  });
}
