import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/app_config.dart';

/// Device and money services. Photos use the real gallery picker when the
/// app talks to the API; location, selfie and payments are still stubs
/// (no backend endpoints yet) that resolve after a short delay.

const _latency = Duration(milliseconds: 400);

/// An image chosen by the person, ready to upload.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.filename});
  final List<int> bytes;
  final String filename;
}

abstract interface class LocationService {
  /// Asks for permission and returns the city shown to others.
  Future<String> verifyLocation();
}

abstract interface class SelfieService {
  /// Runs the liveness check; true when the selfie matches the photos.
  Future<bool> verifySelfie();
}

abstract interface class PhotoService {
  /// Opens the picker; returns null when the person cancels.
  Future<PickedPhoto?> pickPhoto();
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
  Future<PickedPhoto?> pickPhoto() => Future.delayed(
        _latency,
        () => const PickedPhoto(bytes: [0xFF, 0xD8, 0xFF], filename: 'mock.jpg'),
      );
}

/// The system photo picker. Large photos are scaled down before upload;
/// the server makes its own 1080 px display copy.
class GalleryPhotoService implements PhotoService {
  GalleryPhotoService([ImagePicker? picker])
      : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pickPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2160,
      maxHeight: 2160,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    return PickedPhoto(bytes: await file.readAsBytes(), filename: file.name);
  }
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
final photoServiceProvider = Provider<PhotoService>(
  (ref) => ref.watch(appConfigProvider).useMockBackend
      ? const MockPhotoService()
      : GalleryPhotoService(),
);
final paymentServiceProvider =
    Provider<PaymentService>((ref) => const MockPaymentService());
