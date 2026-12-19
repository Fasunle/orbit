import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../models/models.dart';
import '../router/routes.dart';
import '../widgets/common/kit.dart';
import 'session.dart';

/// The phone number being signed in with, entered on Welcome and used by
/// the code screen.
class SignInPhone extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String phone) => state = phone;
}

final signInPhoneProvider = NotifierProvider<SignInPhone, String?>(
  SignInPhone.new,
);

/// `+234 803 ••• 4417`: enough to recognise the number on screen.
String maskPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.length < 8) return phone;
  final last = digits.substring(digits.length - 4);
  if (digits.startsWith('+234') && digits.length >= 10) {
    return '+234 ${digits.substring(4, 7)} ••• $last';
  }
  return '${digits.substring(0, digits.length - 7)} ••• $last';
}

/// Runs a sign-in call, stores the session and moves on: new accounts go
/// to sign-up, existing ones straight to Discover. Errors show a toast.
Future<void> completeSignIn(
  BuildContext context,
  WidgetRef ref,
  Future<AuthResult> Function() signIn,
) async {
  try {
    final result = await signIn();
    await ref.read(sessionProvider.notifier).signedIn(result);
    if (!context.mounted) return;
    final onboarded = result.user?.onboarded ?? false;
    context.go(onboarded ? Routes.discover : Routes.basicInfo);
  } on ApiException catch (e) {
    if (context.mounted) showOrbitToast(context, e.message, error: true);
  }
}

/// Runs [action] and shows its [ApiException] as a toast. Returns false on
/// failure.
Future<bool> runGuarded(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) showOrbitToast(context, e.message, error: true);
    return false;
  }
}
