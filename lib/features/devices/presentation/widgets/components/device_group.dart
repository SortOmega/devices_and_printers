import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/models/device.dart';
import 'device_card.dart';

class DeviceGroup extends StatelessWidget {
  const DeviceGroup({
    required this.title,
    required this.devices,
    required this.selectedDeviceIds,
    required this.onDeviceSelected,
    required this.deviceListenable,
    super.key,
  });

  final String title;
  final List<Device> devices;
  final Set<String> selectedDeviceIds;
  final ValueChanged<String> onDeviceSelected;
  final ValueListenable<Device> Function(String deviceId) deviceListenable;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 168,
              mainAxisExtent: 160,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final deviceId = devices[index].id;
                return LayoutBuilder(
                  builder: (context, constraints) =>
                      ValueListenableBuilder<Device>(
                        key: ValueKey('card:$deviceId'),
                        valueListenable: deviceListenable(deviceId),
                        builder: (context, device, _) => DeviceCard(
                          device: device,
                          isSelected: device.identityIds.any(
                            selectedDeviceIds.contains,
                          ),
                          onSelected: onDeviceSelected,
                          width: constraints.maxWidth < 156
                              ? constraints.maxWidth
                              : 156,
                        ),
                      ),
                );
              },
              childCount: devices.length,
              findChildIndexCallback: (key) {
                if (key is! ValueKey<String>) return null;
                final index = devices.indexWhere(
                  (device) => 'card:${device.id}' == key.value,
                );
                return index < 0 ? null : index;
              },
            ),
          ),
        ),
      ],
    );
  }
}
