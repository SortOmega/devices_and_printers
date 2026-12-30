import 'package:shared_preferences/shared_preferences.dart';

import 'device_cache_codec.dart';
import '../../domain/models/device.dart';

class DeviceCache {
  DeviceCache(this._preferences) : _codec = const DeviceCacheCodec();

  static const String storageKey = 'cached_local_devices';
  final SharedPreferences _preferences;
  final DeviceCacheCodec _codec;

  List<Device> load() {
    final encodedDevices = _preferences.getString(storageKey);
    if (encodedDevices == null || encodedDevices.isEmpty) {
      return const [];
    }
    return _codec.decode(encodedDevices);
  }

  Future<void> save(List<Device> devices) {
    final localDevices = devices
        .where((device) => device.connection != DeviceConnection.network)
        .toList();
    final encodedDevices = _codec.encode(localDevices);
    return _preferences.setString(storageKey, encodedDevices);
  }
}
