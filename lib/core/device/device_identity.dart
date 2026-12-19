import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../config/app_config.dart';

/// Facts about this install that the API needs on every request.
abstract interface class DeviceIdentity {
  /// Stable per-install id. The API tracks sessions and referrals per device.
  Future<String> deviceId();

  /// The device's IANA time zone (`Africa/Lagos`), or null if unknown. Sent
  /// as `X-Time-Zone` so "today", midnight and age match the person's clock.
  Future<String?> timeZone();
}

/// Generates the device id once and keeps it in secure storage. The time
/// zone is read from the OS each time, so travel is picked up.
class PlatformDeviceIdentity implements DeviceIdentity {
  PlatformDeviceIdentity([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'orbit.deviceId';
  final FlutterSecureStorage _storage;
  Future<String>? _id;

  @override
  Future<String> deviceId() => _id ??= _loadOrCreate();

  Future<String> _loadOrCreate() async {
    final existing = await _storage.read(key: _key);
    if (existing != null && existing.length >= 8) return existing;
    final id = newDeviceId();
    await _storage.write(key: _key, value: id);
    return id;
  }

  @override
  Future<String?> timeZone() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (e) {
      debugPrint('Time zone unavailable: $e');
      return null;
    }
  }
}

/// Fixed values for the mock backend and tests.
class FakeDeviceIdentity implements DeviceIdentity {
  const FakeDeviceIdentity({
    this.id = 'test-device-0001',
    this.zone = 'Africa/Lagos',
  });

  final String id;
  final String? zone;

  @override
  Future<String> deviceId() async => id;

  @override
  Future<String?> timeZone() async => zone;
}

/// Random UUID v4 string.
@visibleForTesting
String newDeviceId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

final deviceIdentityProvider = Provider<DeviceIdentity>(
  (ref) => ref.watch(appConfigProvider).useMockBackend
      ? const FakeDeviceIdentity()
      : PlatformDeviceIdentity(),
);
