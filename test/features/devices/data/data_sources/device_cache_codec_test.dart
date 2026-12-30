import 'package:devices_and_printers/features/devices/data/data_sources/device_cache_codec.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const codec = DeviceCacheCodec();

  test('round trips device attributes and nested components', () {
    const device = Device(
      id: 'audio:headset',
      name: 'Studio headset',
      type: DeviceType.headset,
      connection: DeviceConnection.audioJack,
      status: DeviceStatus.active,
      details: 'Available audio device',
      vendor: 'Example vendor',
      connectionPort: 'Headphones',
      additionalDetails: {'card': '2', 'profile': 'analog'},
      components: [
        DeviceComponent(
          id: 'audio:microphone',
          name: 'Microphone',
          type: DeviceType.microphone,
          connection: DeviceConnection.audioJack,
          status: DeviceStatus.active,
          details: 'Input component',
          vendor: 'Example vendor',
          connectionPort: 'Headset microphone',
          additionalDetails: {'source': 'alsa'},
        ),
      ],
    );

    final restored = codec.decode(codec.encode([device])).single;

    expect(restored.id, device.id);
    expect(restored.name, device.name);
    expect(restored.type, device.type);
    expect(restored.connection, device.connection);
    expect(restored.status, device.status);
    expect(restored.details, device.details);
    expect(restored.vendor, device.vendor);
    expect(restored.connectionPort, device.connectionPort);
    expect(restored.additionalDetails, {'card': '2', 'profile': 'analog'});
    expect(restored.components, hasLength(1));
    expect(restored.components.single.id, 'audio:microphone');
    expect(restored.components.single.type, DeviceType.microphone);
    expect(restored.components.single.connection, DeviceConnection.audioJack);
    expect(restored.components.single.status, DeviceStatus.active);
    expect(restored.components.single.connectionPort, 'Headset microphone');
    expect(restored.components.single.additionalDetails, {'source': 'alsa'});
  });

  test('returns no devices for invalid or non-list JSON', () {
    expect(codec.decode('{invalid'), isEmpty);
    expect(codec.decode('{"device":"not a list"}'), isEmpty);
  });

  test('uses safe defaults for unrecognized enum values', () {
    final restored = codec
        .decode(
          '[{"id":"unknown","type":"futureType","status":"futureStatus",'
          '"connection":"futureConnection"}]',
        )
        .single;

    expect(restored.type, DeviceType.unknown);
    expect(restored.status, DeviceStatus.disconnected);
    expect(restored.connection, DeviceConnection.unknown);
  });
}
