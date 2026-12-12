import '../models/models.dart';

/// Fixtures for the mock backend (used when no `API_BASE_URL` is set) and
/// for tests. Screens never read this directly: they go through the
/// repositories in `lib/data/repositories/`.
abstract final class MockData {
  // Signed-in person (Kemi in the onboarding and profile mockups).
  static const firstName = 'Kemi';
  static const birthday = (day: 14, month: 3, year: 1997);
  static const gender = 'Woman';
  static const wantToMeet = 'Men';
  static const hereFor = {'Friendship', 'Dating'};
  static const coinBalance = 120;

  // Sign-up.
  static const phoneNumber = '+2348031234417';
  static const maskedPhone = '+234 803 ••• 4417';
  static const otpPrefill = '481';
  static const verifiedNearbyLabel = '2,400 verified in Lagos';

  static const myInterests = {
    'Afrobeats',
    'Food spots',
    'Tech',
    'Tennis',
    'Art galleries',
    'Road trips',
  };

  /// Discover deck (Discover.dc.html shows Adaeze first).
  static const deck = [
    Person(
      id: 'adaeze',
      name: 'Adaeze',
      age: 27,
      job: 'Product designer',
      area: 'Lekki',
      city: 'Lekki, Lagos',
      distanceKm: 3,
      palette: 0,
      online: true,
      bio: 'Looking for someone to argue about films with over suya. '
          'Weekend art fairs are my thing.',
      lookingFor: 'Dating and friends',
      nationality: 'Nigerian',
      religion: 'Christian',
      languages: 'English, Igbo',
      interests: ['Afrobeats', 'Film photography', 'Brunch', 'Tennis'],
      sharedCount: 3,
    ),
    Person(
      id: 'tobi',
      name: 'Tobi',
      age: 29,
      job: 'Software engineer',
      area: 'Yaba',
      city: 'Yaba, Lagos',
      distanceKm: 2,
      palette: 1,
      online: true,
      bio: 'Building things by day, five-a-side by night. Ask me about '
          'the best amala in Yaba.',
      lookingFor: 'Friendship',
      nationality: 'Nigerian',
      religion: 'Christian',
      languages: 'English, Yoruba',
      interests: ['Tech', 'Football', 'Food spots', 'Gaming'],
      sharedCount: 2,
    ),
    Person(
      id: 'zara',
      name: 'Zara',
      age: 24,
      job: 'Fashion stylist',
      area: 'Ikoyi',
      city: 'Ikoyi, Lagos',
      distanceKm: 3,
      palette: 2,
      bio: 'Thrift queen. Beach days and road trips with a good playlist.',
      lookingFor: 'Dating',
      nationality: 'Ghanaian',
      religion: 'Muslim',
      languages: 'English, Twi',
      interests: ['Fashion', 'Beach days', 'Road trips', 'Afrobeats'],
      sharedCount: 2,
    ),
  ];

  static const filterChips = [
    'Age 25–34',
    'Within 10 km',
    'Nigerian',
    'Christian',
  ];

  static const nearby = [
    PersonSummary(id: 'ada', name: 'Ada', age: 26, distanceKm: 1, palette: 0),
    PersonSummary(id: 'tobi', name: 'Tobi', age: 29, distanceKm: 2, palette: 1),
    PersonSummary(id: 'zara', name: 'Zara', age: 24, distanceKm: 3, palette: 2),
  ];

  static const requests = [
    PersonSummary(
      id: 'tolu',
      name: 'Tolu',
      age: 31,
      subtitle: '4 km · Tech, Tennis',
      palette: 1,
    ),
    PersonSummary(
      id: 'funmi',
      name: 'Funmi',
      age: 27,
      subtitle: '6 km · Food spots, Art',
      palette: 2,
    ),
  ];

  static const sent = [
    PersonSummary(
      id: 'zara',
      name: 'Zara',
      age: 24,
      subtitle: 'Sent 2 days ago',
      palette: 2,
    ),
    PersonSummary(
      id: 'kunle',
      name: 'Kunle',
      age: 30,
      subtitle: 'Sent 4 days ago',
      palette: 3,
    ),
    PersonSummary(
      id: 'nneka',
      name: 'Nneka',
      age: 26,
      subtitle: 'Sent 6 days ago',
      palette: 1,
    ),
  ];

  static const connected = [
    PersonSummary(id: 'adaeze', name: 'Adaeze', palette: 0, online: true),
    PersonSummary(id: 'ife', name: 'Ife', palette: 1, online: true),
    PersonSummary(id: 'bisi', name: 'Bisi', palette: 3),
    PersonSummary(id: 'dayo', name: 'Dayo', palette: 2),
  ];

  /// Chat list, timed relative to [now] so labels look current.
  static List<ChatPreview> chats(DateTime now) {
    DateTime ago(Duration d) => now.subtract(d);
    return [
      ChatPreview(
        personId: 'adaeze',
        name: 'Adaeze',
        lastMessage: 'Saturday works! What time are you free?',
        lastAt: ago(const Duration(minutes: 8)),
        palette: 0,
        unread: 2,
        online: true,
      ),
      ChatPreview(
        personId: 'ife',
        name: 'Ife',
        lastMessage: "Haha, that's exactly what I said",
        lastAt: ago(const Duration(hours: 2)),
        palette: 1,
        online: true,
      ),
      ChatPreview(
        personId: 'bisi',
        name: 'Bisi',
        lastMessage: 'You: See you at the gallery',
        lastAt: ago(const Duration(days: 2)),
        palette: 3,
      ),
      ChatPreview(
        personId: 'dayo',
        name: 'Dayo',
        lastMessage: 'Voice notes are coming soon, right?',
        lastAt: ago(const Duration(days: 3)),
        palette: 2,
      ),
      ChatPreview(
        personId: 'tolu',
        name: 'Tolu',
        lastMessage: 'Connected. Say hello!',
        lastAt: ago(const Duration(days: 4)),
        palette: 1,
      ),
    ];
  }

  static List<ChatMessage> thread(DateTime now) {
    const lines = [
      (false, 'Okay, your film photos are better than mine. Which camera?'),
      (true, 'An old Pentax my uncle gave me. Half the roll is always light leaks.'),
      (true, 'Art fair on Saturday? I hear the Lekki one is good this year.'),
      (false, 'Only if we get suya after. Non-negotiable.'),
    ];
    return [
      for (var i = 0; i < lines.length; i++)
        ChatMessage(
          id: 'm$i',
          mine: lines[i].$1,
          text: lines[i].$2,
          sentAt: now.subtract(Duration(minutes: 30 - i * 5)),
        ),
    ];
  }

  static const icebreakers = [
    'Which Afrobeats song is on repeat for you right now?',
    "Best hike you've done near Lagos?",
    'Settle it: whose jollof wins?',
  ];
}
