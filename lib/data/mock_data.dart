import 'dart:ui' show Color;

import '../theme/tokens.dart';

/// Mock data so every screen runs on its own. Values come from the mockups;
/// coin amounts are examples, and placeholders like [PRICE] stay as written.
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
  static const resendSeconds = 42;
  static const verifiedNearbyLabel = '2,400 verified in Lagos';

  // Basic info options.
  static const genderOptions = ['Woman', 'Man', 'Another option'];
  static const wantToMeetOptions = ['Women', 'Men', 'Everyone'];
  static const hereForOptions = ['Friendship', 'Dating', 'Networking'];
  static const monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  // Interests (Interests.dc.html, in order).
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
  static const myInterests = {
    'Afrobeats',
    'Food spots',
    'Tech',
    'Tennis',
    'Art galleries',
    'Road trips',
  };
  static const minInterests = 3;
  static const maxInterests = 10;

  // Coins.
  static const connectCost = 10;
  static const messageCost = 1;
  static const inviteReward = 20;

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
      colors: OrbitGradients.violetMagenta,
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
      colors: OrbitGradients.tealViolet,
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
      colors: OrbitGradients.magentaOrange,
      bio: 'Thrift queen. Beach days and road trips with a good playlist.',
      lookingFor: 'Dating',
      nationality: 'Ghanaian',
      religion: 'Muslim',
      languages: 'English, Twi',
      interests: ['Fashion', 'Beach days', 'Road trips', 'Afrobeats'],
      sharedCount: 2,
    ),
  ];

  static Person personById(String? id) =>
      deck.firstWhere((p) => p.id == id, orElse: () => deck.first);

  static const filterChips = [
    'Age 25–34',
    'Within 10 km',
    'Nigerian',
    'Christian',
  ];

  static const nearby = [
    (name: 'Ada', age: 26, km: 1, initial: 'A', colors: OrbitGradients.violetMagenta),
    (name: 'Tobi', age: 29, km: 2, initial: 'T', colors: OrbitGradients.tealViolet),
    (name: 'Zara', age: 24, km: 3, initial: 'Z', colors: OrbitGradients.magentaOrange),
  ];

  static const requests = [
    (name: 'Tolu', age: 31, meta: '4 km · Tech, Tennis', colors: OrbitGradients.tealViolet),
    (name: 'Funmi', age: 27, meta: '6 km · Food spots, Art', colors: OrbitGradients.magentaOrange),
  ];

  static const sent = [
    (name: 'Zara', age: 24, meta: 'Sent 2 days ago', colors: OrbitGradients.magentaOrange),
    (name: 'Kunle', age: 30, meta: 'Sent 4 days ago', colors: OrbitGradients.goldMagenta),
    (name: 'Nneka', age: 26, meta: 'Sent 6 days ago', colors: OrbitGradients.tealViolet),
  ];

  static const recentlyConnected = [
    (name: 'Adaeze', colors: OrbitGradients.violetMagenta),
    (name: 'Ife', colors: OrbitGradients.tealViolet),
    (name: 'Bisi', colors: OrbitGradients.goldMagenta),
    (name: 'Dayo', colors: OrbitGradients.magentaOrange),
  ];

  static const chats = [
    ChatPreview('Adaeze', 'Saturday works! What time are you free?', '22:51',
        OrbitGradients.violetMagenta, unread: 2, online: true),
    ChatPreview('Ife', "Haha, that's exactly what I said", '21:10',
        OrbitGradients.tealViolet, online: true),
    ChatPreview('Bisi', 'You: See you at the gallery', 'Tue',
        OrbitGradients.goldMagenta),
    ChatPreview('Dayo', 'Voice notes are coming soon, right?', 'Mon',
        OrbitGradients.magentaOrange),
    ChatPreview('Tolu', 'Connected. Say hello!', 'Sun',
        OrbitGradients.tealViolet),
  ];

  static const thread = [
    (mine: false, text: 'Okay, your film photos are better than mine. Which camera?'),
    (mine: true, text: 'An old Pentax my uncle gave me. Half the roll is always light leaks.'),
    (mine: true, text: 'Art fair on Saturday? I hear the Lekki one is good this year.'),
    (mine: false, text: 'Only if we get suya after. Non-negotiable.'),
  ];

  static const icebreakers = [
    'Which Afrobeats song is on repeat for you right now?',
    "Best hike you've done near Lagos?",
    'Settle it: whose jollof wins?',
  ];
}

/// Someone in the Discover deck.
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.age,
    required this.job,
    required this.area,
    required this.city,
    required this.distanceKm,
    required this.colors,
    required this.bio,
    required this.lookingFor,
    required this.nationality,
    required this.religion,
    required this.languages,
    required this.interests,
    required this.sharedCount,
  });

  final String id;
  final String name;
  final int age;
  final String job;
  final String area;
  final String city;
  final int distanceKm;
  final List<Color> colors;
  final String bio;
  final String lookingFor;
  final String nationality;
  final String religion;
  final String languages;
  final List<String> interests;
  final int sharedCount;

  String get initial => name[0];
}

class ChatPreview {
  const ChatPreview(
    this.name,
    this.last,
    this.time,
    this.colors, {
    this.unread = 0,
    this.online = false,
  });

  final String name;
  final String last;
  final String time;
  final List<Color> colors;
  final int unread;
  final bool online;
}
