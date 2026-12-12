/// Product rules and form options. These are not mock data: they ship with
/// the app. If the API later serves any of them, read them from there and
/// keep these as fallbacks.
abstract final class AppConstants {
  // Coin prices.
  static const connectCost = 10;
  static const messageCost = 1;
  static const inviteReward = 20;

  // Sign-up.
  static const resendSeconds = 42;
  static const genderOptions = ['Woman', 'Man', 'Another option'];
  static const wantToMeetOptions = ['Women', 'Men', 'Everyone'];
  static const hereForOptions = ['Friendship', 'Dating', 'Networking'];
  static const monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const interests = [
    'Afrobeats',
    'Amapiano',
    'Food spots',
    'Tech',
    'Tennis',
    'Football',
    'Art galleries',
    'Road trips',
    'Church',
    'Fitness',
    'Fashion',
    'Startups',
    'Nollywood',
    'Cooking',
    'Travel',
    'Books',
    'Gaming',
    'Photography',
    'Beach days',
    'Comedy',
  ];
  static const minInterests = 3;
  static const maxInterests = 10;
}
