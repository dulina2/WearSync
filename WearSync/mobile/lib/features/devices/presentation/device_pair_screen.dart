import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../domain/device_models.dart';
import 'devices_controller.dart';

/// Phase 11 Wearable Pairing & Registration screen.
/// Shows transparent supported protocols (BLE GATT, Health Connect, HealthKit)
/// alongside a registration form and explicit handling for unsupported hardware.
class DevicePairScreen extends ConsumerStatefulWidget {
  const DevicePairScreen({super.key});

  @override
  ConsumerState<DevicePairScreen> createState() => _DevicePairScreenState();
}

class _DevicePairScreenState extends ConsumerState<DevicePairScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _modelController = TextEditingController();
  final _hardwareIdController = TextEditingController();
  final _firmwareController = TextEditingController();

  WearableProtocol _selectedProtocol = WearableProtocol.ble;
  bool _markUnsupported = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _manufacturerController.dispose();
    _modelController.dispose();
    _hardwareIdController.dispose();
    _firmwareController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String fieldLabel) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldLabel is required';
    }
    if (trimmed.length < 2) {
      return '$fieldLabel must be at least 2 characters';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final status = _markUnsupported || _selectedProtocol == WearableProtocol.sdk
          ? WearableStatus.unsupported
          : WearableStatus.connected;

      final device = await ref
          .read(devicesControllerProvider.notifier)
          .registerDevice(
            CreateDeviceInput(
              name: _nameController.text.trim(),
              manufacturer: _manufacturerController.text.trim(),
              model: _modelController.text.trim(),
              hardwareIdentifier: _hardwareIdController.text.trim(),
              protocol: _selectedProtocol,
              status: status,
              firmwareVersion: _firmwareController.text.trim().isEmpty
                  ? null
                  : _firmwareController.text.trim(),
            ),
          );

      if (!mounted) return;
      WearSyncFeedback.showSuccess(
        context,
        status == WearableStatus.unsupported
            ? '${device.name} saved as Unsupported Hardware.'
            : '${device.name} registered and ready.',
      );
      context.pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Unable to register wearable device. Try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pair Wearable Device')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            Text(
              'Supported Integrations',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'WearSync connects only to open standards or OS-authorized health stores via BLE GATT or Health Connect.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final catalogItem in supportedDeviceCatalog) ...[
              WearSyncCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 18,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            catalogItem.title,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      catalogItem.capabilitiesSummary,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      catalogItem.compatibilityNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (catalogItem.protocol == WearableProtocol.ble) ...[
                      const SizedBox(height: AppSpacing.sm),
                      WearSyncButton(
                        label: 'Scan Nearby BLE Wearables',
                        icon: Icons.bluetooth_searching_outlined,
                        variant: WearSyncButtonVariant.primary,
                        onPressed: () => context.push(AppRoutes.bleScanner),
                      ),
                    ],
                    if (catalogItem.protocol == WearableProtocol.healthConnect) ...[
                      const SizedBox(height: AppSpacing.sm),
                      WearSyncButton(
                        label: 'Open Health Connect Setup',
                        icon: Icons.health_and_safety_outlined,
                        variant: WearSyncButtonVariant.secondary,
                        onPressed: () => context.push(AppRoutes.healthConnect),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Register Wearable',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            WearSyncCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WearSyncTextField(
                      label: 'Device Name',
                      hintText: 'e.g. Polar H10 Strap',
                      controller: _nameController,
                      prefixIcon: Icons.watch_outlined,
                      validator: (v) => _validateRequired(v, 'Device name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncTextField(
                      label: 'Manufacturer',
                      hintText: 'e.g. Polar, Garmin, Generic BLE',
                      controller: _manufacturerController,
                      prefixIcon: Icons.precision_manufacturing_outlined,
                      validator: (v) => _validateRequired(v, 'Manufacturer'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncTextField(
                      label: 'Model',
                      hintText: 'e.g. H10-BLE',
                      controller: _modelController,
                      prefixIcon: Icons.memory_outlined,
                      validator: (v) => _validateRequired(v, 'Model'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncTextField(
                      label: 'Hardware Identifier / BLE MAC or Store ID',
                      hintText: 'e.g. AA:BB:CC:11:22:33 or health_connect_pixel',
                      controller: _hardwareIdController,
                      prefixIcon: Icons.fingerprint_outlined,
                      validator: (v) =>
                          _validateRequired(v, 'Hardware identifier'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Integration Protocol',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<WearableProtocol>(
                      value: _selectedProtocol,
                      decoration: const InputDecoration(),
                      items: WearableProtocol.values
                          .where((p) => p != WearableProtocol.demo)
                          .map(
                            (protocol) => DropdownMenuItem(
                              value: protocol,
                              child: Text(protocol.displayLabel),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedProtocol = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncTextField(
                      label: 'Firmware Version (optional)',
                      hintText: 'e.g. 3.2.0',
                      controller: _firmwareController,
                      prefixIcon: Icons.system_update_alt_outlined,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Flag as Unsupported Protocol'),
                      subtitle: const Text(
                        'Logs device compatibility status without enabling sync.',
                      ),
                      value: _markUnsupported ||
                          _selectedProtocol == WearableProtocol.sdk,
                      onChanged: _selectedProtocol == WearableProtocol.sdk
                          ? null
                          : (val) => setState(() => _markUnsupported = val),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncButton(
                      label: 'Save Device',
                      icon: Icons.check_circle_outline,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            WearSyncCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pairing Troubleshooting',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '1. Ensure Bluetooth is turned on and location/nearby scan permissions are granted.\n'
                    '2. Disconnect the wearable from other companion apps if it blocks simultaneous BLE GATT connections.\n'
                    '3. For proprietary smartwatches, install the vendor app and enable Android Health Connect or Apple HealthKit sync instead.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
