import 'dart:convert';

/// Standard Bluetooth SIG GATT Service and Characteristic UUIDs supported by WearSync.
abstract final class BleGattUuids {
  static const String heartRateService = '180d';
  static const String heartRateMeasurementChar = '2a37';

  static const String batteryService = '180f';
  static const String batteryLevelChar = '2a19';

  static const String deviceInfoService = '180a';
  static const String modelNumberChar = '2a24';
  static const String firmwareRevisionChar = '2a26';
  static const String manufacturerNameChar = '2a29';

  static const Set<String> supportedHealthServices = {
    heartRateService,
    batteryService,
  };

  /// Normalizes either short 16-bit (`180D`) or full 128-bit SIG UUIDs
  /// (`0000180d-0000-1000-8000-00805f9b34fb`) to lowercase 4-char form when possible.
  static String shortUuid(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.length == 4) return lower;
    if (lower.startsWith('0000') && lower.endsWith('-0000-1000-8000-00805f9b34fb') && lower.length == 36) {
      return lower.substring(4, 8);
    }
    return lower;
  }

  static bool hasSupportedHealthService(Iterable<String> serviceUuids) {
    for (final uuid in serviceUuids) {
      if (supportedHealthServices.contains(shortUuid(uuid))) {
        return true;
      }
    }
    return false;
  }
}

/// Pure parsers for standard Bluetooth SIG GATT characteristic byte payloads.
abstract final class BleGattParser {
  /// Parses Bluetooth SIG Heart Rate Measurement characteristic (`0x2A37`).
  /// Supports both UINT8 (flag bit 0 == 0) and UINT16 LE (flag bit 0 == 1).
  /// Returns null when the payload is empty, truncated, or outside physiological bounds (25..250 bpm).
  static int? parseHeartRateBpm(List<int> bytes) {
    if (bytes.length < 2) return null;

    final flags = bytes[0];
    final isUint16 = (flags & 0x01) != 0;

    int bpm;
    if (isUint16) {
      if (bytes.length < 3) return null;
      bpm = bytes[1] | (bytes[2] << 8);
    } else {
      bpm = bytes[1];
    }

    if (bpm < 25 || bpm > 250) return null;
    return bpm;
  }

  /// Parses Bluetooth SIG Battery Level characteristic (`0x2A19`), 0..100%.
  static int? parseBatteryLevel(List<int> bytes) {
    if (bytes.isEmpty) return null;
    final level = bytes[0];
    if (level < 0 || level > 100) return null;
    return level;
  }

  /// Decodes UTF-8 Device Information strings (Manufacturer, Model, Firmware).
  static String? parseUtf8InfoString(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      final decoded = utf8.decode(bytes, allowMalformed: true).replaceAll('\u0000', '').trim();
      return decoded.isEmpty ? null : decoded;
    } catch (_) {
      return null;
    }
  }
}
