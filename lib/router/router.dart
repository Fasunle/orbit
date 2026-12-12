import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/account/delete_account_screen.dart';
import '../screens/account/edit_profile_screen.dart';
import '../screens/account/notifications_screen.dart';
import '../screens/account/profile_link_screen.dart';
import '../screens/account/report_screen.dart';
import '../screens/account/settings_screen.dart';
import '../screens/account/share_profile_screen.dart';
import '../screens/coins/boost_screen.dart';
import '../screens/coins/cash_out_screen.dart';
import '../screens/coins/coin_burst_screen.dart';
import '../screens/coins/coins_screen.dart';
import '../screens/coins/invite_screen.dart';
import '../screens/coins/out_of_coins_screen.dart';
import '../screens/coins/sell_coins_screen.dart';
import '../screens/coins/wallet_screen.dart';
import '../screens/discover/discover_screen.dart';
import '../screens/discover/empty_discover_screen.dart';
import '../screens/discover/filters_screen.dart';
import '../screens/discover/nearby_radar_screen.dart';
import '../screens/gallery/neon_widgets_page.dart';
import '../screens/gallery/screen_gallery.dart';
import '../screens/onboarding/basic_info_screen.dart';
import '../screens/onboarding/interests_screen.dart';
import '../screens/onboarding/matching_screen.dart';
import '../screens/onboarding/phone_code_screen.dart';
import '../screens/onboarding/photos_screen.dart';
import '../screens/onboarding/selfie_screen.dart';
import '../screens/onboarding/splash_screen.dart';
import '../screens/onboarding/verified_screen.dart';
import '../screens/onboarding/verify_screen.dart';
import '../screens/onboarding/welcome_screen.dart';
import '../screens/social/chat_screen.dart';
import '../screens/social/chats_screen.dart';
import '../screens/social/connect_confirm_screen.dart';
import '../screens/social/connected_screen.dart';
import '../screens/social/connections_screen.dart';
import '../screens/social/profile_screen.dart';
import '../screens/social/say_hi_screen.dart';
import '../screens/states/state_screens.dart';
import 'routes.dart';

GoRoute _r(String path, Widget Function(GoRouterState s) build) => GoRoute(
      path: path,
      builder: (context, state) => build(state),
    );

/// Tab roots swap without a slide so the bottom nav feels fixed.
GoRoute _tab(String path, Widget child) => GoRoute(
      path: path,
      pageBuilder: (context, state) =>
          NoTransitionPage(key: state.pageKey, child: child),
    );

/// `?preview=1` (used by the gallery) turns off auto-advance timers.
bool _preview(GoRouterState s) => s.uri.queryParameters['preview'] == '1';

/// Debug builds open on the screen gallery; release builds on the splash.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: kDebugMode ? Routes.gallery : Routes.splash,
    routes: [
      // Onboarding and verification.
      _r(Routes.splash, (_) => const SplashScreen()),
      _r(Routes.splashPreview, (_) => const SplashScreen(autoAdvance: false)),
      _r(Routes.welcome, (_) => const WelcomeScreen()),
      _r(Routes.phoneCode, (_) => const PhoneCodeScreen()),
      _r(Routes.basicInfo, (_) => const BasicInfoScreen()),
      _r(Routes.interests, (_) => const InterestsScreen()),
      _r(Routes.photos, (_) => const PhotosScreen()),
      _r(Routes.selfie, (s) => SelfieScreen(autoAdvance: !_preview(s))),
      _r(Routes.verify, (_) => const VerifyScreen()),
      _r(Routes.verified, (_) => const VerifiedScreen()),
      _r(Routes.matching, (s) => MatchingScreen(autoAdvance: !_preview(s))),

      // Tabs.
      _tab(Routes.discover, const DiscoverScreen()),
      _tab(Routes.connections, const ConnectionsScreen()),
      _tab(Routes.chats, const ChatsScreen()),
      _tab(Routes.settings, const SettingsScreen()),

      // Discover and people.
      _r(Routes.emptyDiscover, (_) => const EmptyDiscoverScreen()),
      _r(Routes.nearby, (_) => const NearbyRadarScreen()),
      _r(Routes.filters, (_) => const FiltersScreen()),
      _r(
        Routes.profile,
        (s) => ProfileScreen(personId: s.uri.queryParameters['id']),
      ),
      _r(
        Routes.connectConfirm,
        (s) => ConnectConfirmScreen(personId: s.uri.queryParameters['id']),
      ),
      _r(Routes.connected, (_) => const ConnectedScreen()),
      _r(Routes.sayHi, (_) => const SayHiScreen()),
      _r(Routes.chat, (s) => ChatScreen(firstMessage: s.extra as String?)),

      // Coins and money.
      _r(Routes.coins, (_) => const CoinsScreen()),
      _r(Routes.outOfCoins, (_) => const OutOfCoinsScreen()),
      _r(
        Routes.coinBurst,
        (s) => CoinBurstScreen(
          added: int.tryParse(s.uri.queryParameters['added'] ?? '') ?? 300,
        ),
      ),
      _r(Routes.boost, (_) => const BoostScreen()),
      _r(Routes.wallet, (_) => const WalletScreen()),
      _r(Routes.invite, (_) => const InviteScreen()),
      _r(Routes.sellCoins, (_) => const SellCoinsScreen()),
      _r(Routes.cashOut, (_) => const CashOutScreen()),

      // Account.
      _r(Routes.editProfile, (_) => const EditProfileScreen()),
      _r(Routes.shareProfile, (_) => const ShareProfileScreen()),
      _r(Routes.profileLink, (_) => const ProfileLinkScreen()),
      _r(Routes.notifications, (_) => const NotificationsScreen()),
      _r(Routes.report, (_) => const ReportScreen()),
      _r(Routes.deleteAccount, (_) => const DeleteAccountScreen()),

      // Development references.
      _r(Routes.gallery, (_) => const ScreenGallery()),
      _r(Routes.widgets, (_) => const NeonWidgetsPage()),
      _r(Routes.motionKit, (_) => const NeonWidgetsPage()),
      _r(Routes.success, (_) => const SuccessStatesScreen()),
      _r(Routes.errors, (_) => const ErrorStatesScreen()),
      _r(Routes.pushCards, (_) => const PushCardsScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
