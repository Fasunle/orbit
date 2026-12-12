import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../models/models.dart';
import '../router/routes.dart';
import '../widgets/common/kit.dart';
import 'session.dart';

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
    context.go(result.user.onboarded ? Routes.discover : Routes.basicInfo);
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
