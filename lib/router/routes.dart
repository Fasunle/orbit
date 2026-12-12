import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Route paths. Screens not built yet open a placeholder (see router.dart).
abstract final class Routes {
  static const splash = '/';
  static const splashPreview = '/splash';
  static const welcome = '/welcome';
  static const phoneCode = '/phone-code';
  static const basicInfo = '/basic-info';
  static const interests = '/interests';
  static const photos = '/photos';
  static const verify = '/verify';
  static const selfie = '/selfie';
  static const verified = '/verified';
  static const matching = '/matching';

  // Tabs.
  static const discover = '/discover';
  static const connections = '/connections';
  static const chats = '/chats';
  static const settings = '/settings';

  static const emptyDiscover = '/discover/empty';
  static const nearby = '/nearby';
  static const filters = '/filters';
  static const profile = '/profile';
  static const connectConfirm = '/connect-confirm';
  static const connected = '/connected';
  static const sayHi = '/say-hi';
  static const chat = '/chat';

  static const coins = '/coins';
  static const outOfCoins = '/out-of-coins';
  static const coinBurst = '/coins-added';
  static const boost = '/boost';
  static const wallet = '/wallet';
  static const invite = '/invite';
  static const sellCoins = '/sell-coins';
  static const cashOut = '/cash-out';

  static const editProfile = '/edit-profile';
  static const shareProfile = '/share-profile';
  static const profileLink = '/p/kemi';
  static const notifications = '/notifications';
  static const pushCards = '/gallery/push-cards';
  static const success = '/gallery/success';
  static const errors = '/gallery/errors';
  static const report = '/report';
  static const deleteAccount = '/delete-account';
  static const motionKit = '/gallery/motion-kit';

  static const gallery = '/gallery';
  static const widgets = '/gallery/widgets';
}

/// Back that also works when a screen was opened straight from the gallery:
/// pops if there is somewhere to go, otherwise goes to [fallback] (the
/// mockup's back `href`).
void goBack(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}
