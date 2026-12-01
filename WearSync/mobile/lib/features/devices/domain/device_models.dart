import '../../../core/constants/app_constants.dart';

/// Communication / ingestion protocol for a registered wearable or platform health store.
enum WearableProtocol {
  ble('BLE', 'Bluetooth Low Energy (GATT)', DataProvenance.bleGatt),
  healthConnect(
    'HEALTH_CONNECT',
    'Android Health Connect',
    DataProvenance.healthConnect,
  ),
  healthKit('HEALTHKIT', 'Apple HealthKit', DataProvenance.healthKit),
  sdk('SDK', 'Manufacturer SDK (Limited)', DataProvenance.manufacturerSdk),
  demo('DEMO', 'Demonstration Mode', DataProvenance.demo);

  const WearableProtocol(this.apiValue, this.displayLabel, this.provenance);

  final String apiValue;
  final String displayLabel;
  final DataProvenance provenance;

  static WearableProtocol fromApi(String? raw) {
    return WearableProtocol.values.firstWhere(
      (item) => item.apiValue == raw,
      orElse: () => WearableProtocol.ble,
    );
  }
}

/// Lifecycle state stored for a wearable device.
enum WearableStatus {
  connected('CONNECTED', 'Connected'),
  connecting('CONNECTING', 'Connecting'),
  disconnected('DISCONNECTED', 'Disconnected'),
  pairing('PAIRING', 'Pairing'),
  synchronizing('SYNCHRONIZING', 'Syncing'),
  failed('FAILED', 'Connection Failed'),
  unsupported('UNSUPPORTED', 'Unsupported Hardware');

  const WearableStatus(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  bool get canSync => this != WearableStatus.unsupported;

  static WearableStatus fromApi(String? raw) {
    return WearableStatus.values.firstWhere(
      (item) => item.apiValue == raw,
      orElse: () => WearableStatus.disconnected,
    );
  }
}

class DeviceConnectionEvent {
  const DeviceConnectionEvent({
    required this.id,
    required this.eventType,
    required this.occurredAt,
    this.errorCode,
  });

  final String id;
  final String eventType;
  final String? errorCode;
  final DateTime occurredAt;

  factory DeviceConnectionEvent.fromJson(Map<String, dynamic> json) {
    return DeviceConnectionEvent(
      id: (json['id'] ?? '').toString(),
      eventType: (json['eventType'] ?? 'UNKNOWN').toString(),
      errorCode: json['errorCode']?.toString(),
      occurredAt:
          DateTime.tryParse((json['occurredAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

class DeviceSyncLog {
  const DeviceSyncLog({
    required this.id,
    required this.dataSource,
    required this.status,
    required this.recordsSynced,
    required this.startedAt,
    this.completedAt,
    this.errorDetail,
  });

  final String id;
  final String dataSource;
  final String status;
  final int recordsSynced;
  final String? errorDetail;
  final DateTime startedAt;
  final DateTime? completedAt;

  factory DeviceSyncLog.fromJson(Map<String, dynamic> json) {
    return DeviceSyncLog(
      id: (json['id'] ?? '').toString(),
      dataSource: (json['dataSource'] ?? 'BLE_GATT').toString(),
      status: (json['status'] ?? 'SUCCESS').toString(),
      recordsSynced: (json['recordsSynced'] as num?)?.toInt() ?? 0,
      errorDetail: json['errorDetail']?.toString(),
      startedAt:
          DateTime.tryParse((json['startedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
    );
  }
}

class WearableDevice {
  const WearableDevice({
    required this.id,
    required this.name,
    required this.manufacturer,
    required this.model,
    required this.hardwareIdentifier,
    required this.protocol,
    required this.status,
    this.batteryLevel,
    this.firmwareVersion,
    this.lastSyncedAt,
    this.connections = const [],
    this.syncLogs = const [],
  });

  final String id;
  final String name;
  final String manufacturer;
  final String model;
  final String hardwareIdentifier;
  final WearableProtocol protocol;
  final WearableStatus status;
  final int? batteryLevel;
  final String? firmwareVersion;
  final DateTime? lastSyncedAt;
  final List<DeviceConnectionEvent> connections;
  final List<DeviceSyncLog> syncLogs;

  WearableDevice copyWith({
    String? name,
    WearableStatus? status,
    int? batteryLevel,
    String? firmwareVersion,
    DateTime? lastSyncedAt,
    List<DeviceConnectionEvent>? connections,
    List<DeviceSyncLog>? syncLogs,
  }) {
    return WearableDevice(
      id: id,
      name: name ?? this.name,
      manufacturer: manufacturer,
      model: model,
      hardwareIdentifier: hardwareIdentifier,
      protocol: protocol,
      status: status ?? this.status,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      connections: connections ?? this.connections,
      syncLogs: syncLogs ?? this.syncLogs,
    );
  }

  factory WearableDevice.fromJson(Map<String, dynamic> json) {
    final rawConnections = json['connections'] as List<dynamic>? ?? const [];
    final rawSyncLogs = json['syncLogs'] as List<dynamic>? ?? const [];

    return WearableDevice(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Wearable Device').toString(),
      manufacturer: (json['manufacturer'] ?? 'Unknown').toString(),
      model: (json['model'] ?? 'Unknown Model').toString(),
      hardwareIdentifier: (json['hardwareIdentifier'] ?? '').toString(),
      protocol: WearableProtocol.fromApi(json['protocol']?.toString()),
      status: WearableStatus.fromApi(json['status']?.toString()),
      batteryLevel: (json['batteryLevel'] as num?)?.toInt(),
      firmwareVersion: json['firmwareVersion']?.toString(),
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'].toString())
          : null,
      connections: rawConnections
          .whereType<Map<String, dynamic>>()
          .map(DeviceConnectionEvent.fromJson)
          .toList(),
      syncLogs: rawSyncLogs
          .whereType<Map<String, dynamic>>()
          .map(DeviceSyncLog.fromJson)
          .toList(),
    );
  }
}

class CreateDeviceInput {
  const CreateDeviceInput({
    required this.name,
    required this.manufacturer,
    required this.model,
    required this.hardwareIdentifier,
    required this.protocol,
    this.status = WearableStatus.connected,
    this.batteryLevel,
    this.firmwareVersion,
  });

  final String name;
  final String manufacturer;
  final String model;
  final String hardwareIdentifier;
  final WearableProtocol protocol;
  final WearableStatus status;
  final int? batteryLevel;
  final String? firmwareVersion;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'manufacturer': manufacturer,
      'model': model,
      'hardwareIdentifier': hardwareIdentifier,
      'protocol': protocol.apiValue,
      'status': status.apiValue,
      if (batteryLevel != null) 'batteryLevel': batteryLevel,
      if (firmwareVersion != null && firmwareVersion!.isNotEmpty)
        'firmwareVersion': firmwareVersion,
    };
  }
}

class SupportedDeviceCatalogItem {
  const SupportedDeviceCatalogItem({
    required this.title,
    required this.protocol,
    required this.capabilitiesSummary,
    required this.compatibilityNote,
  });

  final String title;
  final WearableProtocol protocol;
  final String capabilitiesSummary;
  final String compatibilityNote;
}

const List<SupportedDeviceCatalogItem> supportedDeviceCatalog = [
  SupportedDeviceCatalogItem(
    title: 'Standard BLE GATT Fitness Sensors',
    protocol: WearableProtocol.ble,
    capabilitiesSummary:
        'Reads Heart Rate (0x180D), Battery Level (0x180F), and Device Info (0x180A).',
    compatibilityNote:
        'Works with open GATT chest straps, rings, and fitness bands. Proprietary encrypted watches are flagged as Unsupported.',
  ),
  SupportedDeviceCatalogItem(
    title: 'Android Health Connect',
    protocol: WearableProtocol.healthConnect,
    capabilitiesSummary:
        'Reads authorized steps, active calories, heart rate, and sleep sessions synced by vendor companion apps.',
    compatibilityNote:
        'Requires Health Connect installed (Android 14 built-in or Play Store app on Android 8–13) and explicit user permission.',
  ),
  SupportedDeviceCatalogItem(
    title: 'Apple HealthKit (iOS)',
    protocol: WearableProtocol.healthKit,
    capabilitiesSummary:
        'Reads authorized iOS Health app step, heart-rate, workout, and sleep records.',
    compatibilityNote:
        'Requires iOS physical device with HealthKit capability enabled and user authorization.',
  ),
];
