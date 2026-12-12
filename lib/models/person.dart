import 'dart:ui' show Color;

import '../theme/tokens.dart';
import 'json.dart';

/// Gradient behind someone's avatar or photo card. The API may send a
/// `palette` index; otherwise one is picked from the id so it stays stable.
List<Color> paletteFor(int index) =>
    OrbitGradients.avatarPalettes[index % OrbitGradients.avatarPalettes.length];

int paletteFromId(String id) =>
    id.codeUnits.fold<int>(0, (a, b) => a + b) %
    OrbitGradients.avatarPalettes.length;

/// A full profile: the Discover card and the Profile screen.
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.age,
    required this.job,
    required this.area,
    required this.city,
    required this.distanceKm,
    required this.bio,
    required this.lookingFor,
    required this.nationality,
    required this.religion,
    required this.languages,
    required this.interests,
    required this.sharedCount,
    this.palette = 0,
    this.online = false,
    this.verified = true,
  });

  final String id;
  final String name;
  final int age;
  final String job;
  final String area;
  final String city;
  final int distanceKm;
  final String bio;
  final String lookingFor;
  final String nationality;
  final String religion;
  final String languages;
  final List<String> interests;
  final int sharedCount;
  final int palette;
  final bool online;
  final bool verified;

  String get initial => name.isEmpty ? '?' : name[0];
  List<Color> get colors => paletteFor(palette);

  factory Person.fromJson(Map<String, dynamic> j) {
    final id = j.str('id');
    return Person(
      id: id,
      name: j.str('name'),
      age: j.integer('age'),
      job: j.str('job'),
      area: j.str('area'),
      city: j.str('city'),
      distanceKm: j.integer('distanceKm'),
      bio: j.str('bio'),
      lookingFor: j.str('lookingFor'),
      nationality: j.str('nationality'),
      religion: j.str('religion'),
      languages: j.str('languages'),
      interests: j.strings('interests'),
      sharedCount: j.integer('sharedCount'),
      palette: j.intOr('palette', paletteFromId(id)),
      online: j.boolOr('online', false),
      verified: j.boolOr('verified', true),
    );
  }
}

/// A short row about someone: nearby, requests, sent and connected lists.
class PersonSummary {
  const PersonSummary({
    required this.id,
    required this.name,
    this.age,
    this.subtitle = '',
    this.distanceKm,
    this.palette = 0,
    this.online = false,
  });

  final String id;
  final String name;
  final int? age;

  /// For example "4 km · Tech, Tennis" or "Sent 2 days ago".
  final String subtitle;
  final int? distanceKm;
  final int palette;
  final bool online;

  String get initial => name.isEmpty ? '?' : name[0];
  List<Color> get colors => paletteFor(palette);
  String get nameAndAge => age == null ? name : '$name, $age';

  factory PersonSummary.fromJson(Map<String, dynamic> j) {
    final id = j.str('id');
    return PersonSummary(
      id: id,
      name: j.str('name'),
      age: j.intOrNull('age'),
      subtitle: j.strOr('subtitle', ''),
      distanceKm: j.intOrNull('distanceKm'),
      palette: j.intOr('palette', paletteFromId(id)),
      online: j.boolOr('online', false),
    );
  }
}
