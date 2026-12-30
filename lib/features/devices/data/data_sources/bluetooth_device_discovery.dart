import '../../domain/models/device.dart';
import 'bluetooth_device_parser.dart';
import 'system_command_runner.dart';

class BluetoothDeviceDiscovery {
  BluetoothDeviceDiscovery(this._commandRunner);

  final SystemCommandRunner _commandRunner;
  final _parser = const BluetoothDeviceParser();

  Future<List<Device>> discover() async {
    final results = await Future.wait([
      _commandRunner.run('bluetoothctl', ['devices']),
      _commandRunner.run('bluetoothctl', ['devices', 'Connected']),
    ]);
    final devicesOutput = results[0].stdout;
    final connectedDevicesOutput = results[1].stdout;
    final addresses = _parser.addresses(devicesOutput);
    final infoResults = await Future.wait([
      for (final address in addresses)
        _commandRunner.run('bluetoothctl', ['info', address]),
    ]);
    final infoByAddress = <String, String>{
      for (var index = 0; index < addresses.length; index++)
        addresses[index]: infoResults[index].stdout,
    };

    return _parser.parse(devicesOutput, connectedDevicesOutput, infoByAddress);
  }
}
