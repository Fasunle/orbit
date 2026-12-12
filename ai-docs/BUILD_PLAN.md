# ORBIT build plan

Plan for building the theme, the neon widgets and all 40 screens from [README.md](README.md), in the README's build order, in batches of about five. No code has been written yet.

## Decision: Flutter, at the repo root

The app is built in Flutter, as the README asks, directly in the repo root (`lib/`, `android/`, `ios/`, `pubspec.yaml`). The earlier Kotlin + Compose starter (`app/`, root Gradle files) is still in the repo, untouched; it is no longer used.

Material comes from `package:material_ui` (Flutter 3.50 moved it out of `package:flutter/material.dart`).

## Progress

- [x] Batch 0: theme, tokens, neon widgets, shared components, router, gallery
- [x] Batch 1: Splash, Welcome, PhoneCode, BasicInfo, Interests
- [ ] Batches 2 to 8

## Fixes to the mockups (applied unless told otherwise)

1. **Onboarding step numbers.** Interests and Photos are both "3 / 6". Verify is "4 / 6" but already shows the selfie as DONE, and Selfie is "5 / 6" with its back button going to Photos. New numbering: Phone 1, Basics 2, Interests 3, Photos 4, Selfie 5, Location 6.
2. **Bottom nav.** On Discover the Profile tab opens Profile.dc.html (someone else's profile); everywhere else it opens Settings. Connections links to `#` on every screen. Follow the README tabs (Discover, Connections, Chats, Profile → Settings) and use the cyan-bordered nav from EmptyDiscover.
3. **Chat back button** goes to Discover in the mockup; send it to Chats.
4. **Screens with no way in:**
   - Report: open from Profile's "More" button and Chat's safety button.
   - ShareProfile, DeleteAccount, Boost: reachable from the screen gallery only, because adding Settings rows would change the copy. Entry points still to be decided.
5. **Contrast.** White text on red #FF5C7A is about 3:1, below the README's 4.5:1 rule. This affects the offline toast, "Send report" and "Delete my account". Use #0B0A1A text on the red unless white is preferred.
6. **Coin selling and cash-out.** Apple and Google restrict selling coins bought in the app, and paying out cash in Nigeria may need a licence (see the notes in `screens/canvas.json`). Build these screens against stub services only.

## Batch 0: foundation (no screens)

**Setup**
- Project scaffold, packages, `analysis_options` with strict lints, fonts (Unbounded, Inter).
- `lib/theme/tokens.dart`:
  - The README token table.
  - Extra colours used in the mockups:
    - card border: #3A2F6E
    - tinted panels: #12213A, #1E3B2E, #2A2210, #221A44, #3A1424, #2A1F5C, #1F1A0C
    - shimmer: #B06BFF, #FF4FA3
  - Avatar gradient pairs: #6A3DF5→#D61F73, #0FA3B8→#6A3DF5, #D61F73→#FF8A3D, #FFC83D→#D61F73, #3B3766→#1E1C3A.
  - Radii, spacing and text styles.
- `lib/theme/app_theme.dart`: `ThemeData` built from the tokens.

**Neon widgets** (`lib/widgets/neon/`), checked against MotionKit timings:
- NeonButton (3 s cyan↔magenta glow), with an optional coin-cost badge ("Connect 10").
- NeonCard.
- ShimmerHeading (4 s slide), supporting a cyan span inside the heading and the gradient "connected." word.
- CoinIcon and CoinChip (gold glow 2.6 s, on or off).
- GlowAvatar, sizes 36 to 96.
- DriftingOrbs (11 s, alternate) with variants: default violet + magenta, single teal (Verify), gold (Coins), magenta (Discover).
- RadarPing (scale 0.55 → 1.7, 2.4 s), OrbitRing (spinning arc, 1.6 to 4.5 s), NeonFlicker (5 s), CoinRain (18 coins, painted, about 3 s), BounceDots (1.2 s), BlinkDot (1.6 s), FloatY (2.4 s), ShimmerBorder.
- One reduce-motion check (`MediaQuery.disableAnimations`) read by every animation; with it on, everything shows its still state.

**Shared components** (`lib/widgets/common/`):
- Buttons: SecondaryButton (52, outline), TextButton, DangerButton.
- Headers: AppHeader in three versions (back + ORBIT + step count; back + title + action; large title + coin chip), StepProgress (6 segments).
- Lists: SectionLabel, ListGroup / ListRow (32 px icon box, title, subtitle, chevron or switch), NeonSwitch.
- Chips and tags: SelectChip, Pill / Tag (cyan, muted, gold, glass), SegmentedTabs.
- Form fields: TextField skin (focus cyan, error red), OtpBoxes, range and single slider skins.
- Overlays: BottomSheetFrame, BottomNav, InfoBanner (cyan, gold, violet, red tints), Toast, StatusCard.
- Content tiles: PhotoTile (gradient + initial, MAIN tag, dashed add / optional), PersonRow, TxRow, ChatBubble (in / out), Composer.

**Data, services and routing**
- `lib/data/mock_data.dart`: users (Kemi as the signed-in user; Adaeze, Tolu, Funmi, Ife, Bisi, Dayo, Ada, Tobi, Zara, Chidi, Mo), chats, transactions, notifications, interests, coin packs and plans with [PRICE] / NGN [AMOUNT] kept as written.
- `lib/services/` stubs: auth (phone, Apple, Google), verification (selfie, location), location, store, wallet, cash-out, share, notifications.
- go_router with one shell for the four tabs. OutOfCoins, ConnectConfirm and Report open as bottom sheets (and as plain routes in the gallery).
- `/gallery` route listing all 40 screens by number.

**Check:** `flutter analyze` clean; a gallery page shows every neon widget with reduce motion on and off.

## Screen batches (README order)

Each batch ends with: `flutter analyze` at zero warnings, a side-by-side check against the HTML at 390 × 844, and gallery entries for the new screens. Icons map to Lucide or Material Symbols per screen.

| Batch | Screens | Tricky parts |
|---|---|---|
| 1 | Splash, Welcome, PhoneCode, BasicInfo, Interests | Splash orbit rings and glowing dots, three tilted letter cards on Welcome, 6-box OTP with a cursor box, birthday dropdowns, chip limit of 3 to 10 |
| 2 | Main (photos), Verify, Selfie, Verified, Matching | 3×2 photo grid with dashed "add" tiles, map panel, conic progress ring on Selfie, rotating halo on Verified, four avatars orbiting while staying upright on Matching |
| 3 | Discover, EmptyDiscover, NearbyRadar, Filters, Profile | 476 px card with a giant letter and glow, radar sweep and pings, range and single sliders, profile hero with page dots |
| 4 | ConnectConfirm, Connected, SayHi, Connections, Chats | Sheet over a dimmed profile, tilted overlapping cards with sparkles, overlapping avatars on SayHi, segmented tabs, unread badges |
| 5 | Chat, Coins, OutOfCoins, CoinBurst, Boost | Incoming and outgoing bubbles, composer with the coin line, gold-glowing balance card, CoinRain timings, two counter-rotating rings on Boost |
| 6 | Wallet, Invite, SellCoins, CashOut, Settings | Gradient wallet card, 10-segment invite progress, ± stepper with fee breakdown, Settings list groups with a switch |
| 7 | EditProfile, ShareProfile, ProfileLink, Notifications, PushCards | Reorderable photo grid, story-card preview, social share buttons, accept / decline in the activity feed; PushCards becomes a reference page plus FCM payload models, not a real screen |
| 8 | Success, Errors, Report, DeleteAccount, MotionKit | Success and error states also become reusable `showOrbitToast` / `showOrbitDialog` helpers, Report's radio group plus block switch, MotionKit as the live demo of every neon widget |
