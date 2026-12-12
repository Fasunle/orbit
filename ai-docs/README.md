# ORBIT meetup app: design handoff for Flutter

This folder holds the 40 screen designs for the meetup app MVP (working name ORBIT) and the rules for building them in Flutter. Read this whole file before writing any code.

## What is in here

- `screens/*.dc.html`: one HTML mockup per screen, each 390 x 844 (an iPhone-sized frame). The inline `style` attributes are the source of truth for sizes, spacing, colors, radii and type. The `<style>` block at the top of each file holds the neon animation keyframes.
- `screens/canvas.json`: the screen list with titles, in order.
- These are design mockups, not app code. Rebuild each one as native Flutter widgets. Never load the HTML in a WebView.

## Stack

- Flutter (latest stable), Dart null safety, iOS and Android.
- State: flutter_riverpod. Routing: go_router.
- Fonts: google_fonts (Unbounded for display and headings, Inter for everything else).
- Animation: flutter_animate for glows, pulses, shimmer and drift; plain AnimationController where a custom painter is clearer (radar sweep, orbit rings, coin rain).
- No backend yet. Use mock data from `lib/data/mock_data.dart` so every screen runs on its own.

## Design tokens (put these in `lib/theme/tokens.dart`)

| Token | Value | Use |
|---|---|---|
| bg | #0B0A1A | screen background |
| surface1 | #16142B | cards, groups, inputs |
| surface2 | #0E0D22 | nav bar, inner panels |
| surface3 | #1E1C3A | pills |
| border1 | #2E2A52 | dividers (cards now use #3A2F6E) |
| border2 | #3B3766 | secondary button border |
| muted | #A9A6C8 | secondary text |
| cyan | #22E4FF | live signals, links, section labels |
| gold | #FFC83D | coins |
| green | #5CF2A6 | success, verified, online |
| red | #FF5C7A | errors, destructive |
| violet | #6A3DF5 | gradient start |
| magenta | #D61F73 | gradient end, active nav |
| actionGradient | linear 90deg #6A3DF5 to #D61F73 | primary buttons, active chips, toggles |

- Radii: buttons 28 (56 high) or 26 (52 high), cards and groups 18, chips 18 (36 high), pills 11 (22 high), icon boxes 10.
- Screen padding: 20 left and right, 20 top, 24 bottom unless the HTML says otherwise.
- Type: page headings Unbounded 800 at 22 to 30; header titles Unbounded 600 16; body Inter 14 (line height 1.5); captions Inter 12 to 13; section labels Inter 600 11, uppercase, letter spacing 0.12em, cyan.
- Touch targets at least 44 x 44.

## Neon look (applies on every screen)

Build these once as reusable widgets in `lib/widgets/neon/` and use them everywhere:

1. **NeonButton**: action gradient, radius 28, height 56; box shadow pulses between cyan (0 0 10 + 0 0 26 at 45%) and magenta (0 0 16 + 0 0 44 at 60%), 3 s ease-in-out loop.
2. **NeonCard**: surface1, 1 px border #3A2F6E, inner top highlight cyan at 28%, outer violet glow blur 22 at 16%.
3. **ShimmerHeading**: gradient text cyan to #B06BFF to #FF4FA3, sliding every 4 s, with a soft violet drop shadow. Use on the main heading of each screen.
4. **CoinChip / CoinIcon**: gold circle with darker inner ring; chip border gold with a gold glow pulsing every 2.6 s.
5. **GlowAvatar**: gradient circle with initial, 2 px cyan ring at 35% and magenta glow.
6. **DriftingOrbs**: two large blurred circles (violet 35%, magenta 22%, blur 90) behind content, slowly drifting 24 px right and 36 px up with scale 1.12, 11 s, alternate.
7. Radar ping, orbit spin, neon flicker and coin rain: see `screens/MotionKit.dc.html` (screen 40) for timings.

Accessibility: when `MediaQuery.of(context).disableAnimations` is true, every animation stops and widgets show their still state. Keep text contrast at least 4.5:1.

## Screens (build in this order)

Navigation: bottom nav has four tabs: Discover, Connections, Chats, Profile (Settings). Links between screens follow the `href` values inside each HTML file.

| # | File | Screen |
|---|---|---|
| 8 | Splash.dc.html | Splash |
| 9 | Welcome.dc.html | Welcome and sign-up |
| 26 | PhoneCode.dc.html | Phone code |
| 27 | BasicInfo.dc.html | Basic info |
| 28 | Interests.dc.html | Interests |
| 1 | Main.dc.html | Onboarding: photos (at least 3) |
| 2 | Verify.dc.html | Location check |
| 29 | Selfie.dc.html | Selfie check |
| 38 | Verified.dc.html | You're verified |
| 35 | Matching.dc.html | Matching loader |
| 3 | Discover.dc.html | Discover |
| 14 | EmptyDiscover.dc.html | Discover: no one left |
| 34 | NearbyRadar.dc.html | People nearby radar |
| 12 | Filters.dc.html | Discovery filters |
| 4 | Profile.dc.html | Profile |
| 30 | ConnectConfirm.dc.html | Connect confirmation |
| 19 | Connected.dc.html | Connection accepted |
| 39 | SayHi.dc.html | New connection: say hi |
| 31 | Connections.dc.html | Connections |
| 32 | Chats.dc.html | Chats list |
| 5 | Chat.dc.html | Chat |
| 6 | Coins.dc.html | Coin store and plans |
| 7 | OutOfCoins.dc.html | Out of coins (bottom sheet) |
| 37 | CoinBurst.dc.html | Coins added |
| 36 | Boost.dc.html | Boost |
| 15 | Wallet.dc.html | Wallet |
| 16 | Invite.dc.html | Invite friends |
| 17 | SellCoins.dc.html | Sell coins |
| 18 | CashOut.dc.html | Cash out |
| 10 | Settings.dc.html | Settings |
| 11 | EditProfile.dc.html | Edit profile |
| 24 | ShareProfile.dc.html | Share your profile |
| 25 | ProfileLink.dc.html | Shared profile link (what a visitor sees) |
| 13 | Notifications.dc.html | Activity inbox |
| 22 | PushCards.dc.html | Push notification designs (reference for FCM payloads, not a screen) |
| 20 | Success.dc.html | Success states (reusable snackbars and dialogs) |
| 21 | Errors.dc.html | Error states (reusable snackbars and dialogs) |
| 23 | Report.dc.html | Report and block |
| 33 | DeleteAccount.dc.html | Delete account |
| 40 | MotionKit.dc.html | Neon motion kit (reference only) |

## Rules for the build

- Match the mockups as closely as Flutter allows: same order, spacing, sizes, colors and copy. Keep every word as written.
- Placeholders like [PRICE] and NGN [AMOUNT] stay as placeholders in mock data; coin amounts are examples.
- Plain stroke icons in the HTML are inline SVG; use the closest Material Symbols or Lucide icon, or flutter_svg with the same path.
- No real payments, sign-in or location calls yet; stub them behind interfaces in `lib/services/`.
- Show each screen in a `ScreenGallery` route during development so every screen can be opened directly.
- After each batch of screens, run `flutter analyze` and fix every warning.
