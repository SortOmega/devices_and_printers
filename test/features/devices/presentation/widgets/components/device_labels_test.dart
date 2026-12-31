import 'package:devices_and_printers/features/devices/presentation/widgets/components/device_labels.dart';
import 'package:devices_and_printers/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('localizes the USB and Bluetooth technical detail labels', () async {
    final english = await AppLocalizations.delegate.load(const Locale('en'));
    final spanish = await AppLocalizations.delegate.load(const Locale('es'));

    expect(detailLabel('usbSerialNumber', english), 'USB serial number');
    expect(detailLabel('bluetoothModalias', english), 'Bluetooth modalias');
    expect(detailLabel('usbSerialNumber', spanish), 'Número de serie USB');
    expect(detailLabel('bluetoothModalias', spanish), 'Modalias de Bluetooth');
  });
}
