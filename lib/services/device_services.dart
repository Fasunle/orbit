import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Device and money services. No real calls yet (README: stub payments,
/// location and camera behind interfaces); every method resolves after a
/// short delay with a plausible result.

const _latency = Duration(milliseconds: 400);

abstract interface class LocationService {
  /// Asks for permission and returns the city shown to others.
  Future<String> verifyLocation();
}

abstract interface class SelfieService {
  /// Runs the liveness check; true when the selfie matches the photos.
  Future<bool> verifySelfie();
}

abstract interface class PhotoService {
  /// Opens the picker; returns false when the person cancels.
  Future<bool> pickPhoto();
}

abstract interface class PaymentService {
  /// Buys a coin pack or plan. Returns true on success.
  Future<bool> purchase(String productId);

  /// Sends a cash-out to the saved bank account.
  Future<bool> cashOut(int amountNaira);
}

class MockLocationService implements LocationService {
  const MockLocationService();
  @override
  Future<String> verifyLocation() =>
      Future.delayed(_latency, () => 'Lekki, Lagos');
}

class MockSelfieService implements SelfieService {
  const MockSelfieService();
  @override
  Future<bool> verifySelfie() => Future.delayed(_latency, () => true);
}

class MockPhotoService implements PhotoService {
  const MockPhotoService();
  @override
  Future<bool> pickPhoto() => Future.delayed(_latency, () => true);
}

class MockPaymentService implements PaymentService {
  const MockPaymentService();
  @override
  Future<bool> purchase(String productId) =>
      Future.delayed(_latency, () => true);
  @override
  Future<bool> cashOut(int amountNaira) =>
      Future.delayed(_latency, () => true);
}

final locationServiceProvider =
    Provider<LocationService>((ref) => const MockLocationService());
final selfieServiceProvider =
    Provider<SelfieService>((ref) => const MockSelfieService());
final photoServiceProvider =
    Provider<PhotoService>((ref) => const MockPhotoService());
final paymentServiceProvider =
    Provider<PaymentService>((ref) => const MockPaymentService());
