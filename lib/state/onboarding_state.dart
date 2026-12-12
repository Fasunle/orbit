import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../data/mock_data.dart';

/// What the person has entered during sign-up so far.
class OnboardingDraft {
  const OnboardingDraft({
    required this.firstName,
    required this.birthday,
    required this.gender,
    required this.wantToMeet,
    required this.hereFor,
    required this.interests,
  });

  final String firstName;
  final DateTime birthday;
  final String gender;
  final String wantToMeet;
  final Set<String> hereFor;
  final Set<String> interests;

  OnboardingDraft copyWith({
    String? firstName,
    DateTime? birthday,
    String? gender,
    String? wantToMeet,
    Set<String>? hereFor,
    Set<String>? interests,
  }) =>
      OnboardingDraft(
        firstName: firstName ?? this.firstName,
        birthday: birthday ?? this.birthday,
        gender: gender ?? this.gender,
        wantToMeet: wantToMeet ?? this.wantToMeet,
        hereFor: hereFor ?? this.hereFor,
        interests: interests ?? this.interests,
      );
}

/// Whole years between [birthday] and [today].
int ageOn(DateTime birthday, DateTime today) {
  var age = today.year - birthday.year;
  final hadBirthday = today.month > birthday.month ||
      (today.month == birthday.month && today.day >= birthday.day);
  if (!hadBirthday) age--;
  return age;
}

/// Days in [month] (1 to 12) of [year].
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

class OnboardingController extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => OnboardingDraft(
        firstName: MockData.firstName,
        birthday: DateTime(
          MockData.birthday.year,
          MockData.birthday.month,
          MockData.birthday.day,
        ),
        gender: MockData.gender,
        wantToMeet: MockData.wantToMeet,
        hereFor: MockData.hereFor,
        interests: MockData.myInterests,
      );

  void setFirstName(String value) =>
      state = state.copyWith(firstName: value.trim());

  /// Changes one part of the birthday, keeping the day valid for the month.
  void setBirthday({int? day, int? month, int? year}) {
    final y = year ?? state.birthday.year;
    final m = month ?? state.birthday.month;
    final d = (day ?? state.birthday.day).clamp(1, daysInMonth(y, m));
    state = state.copyWith(birthday: DateTime(y, m, d));
  }

  void setGender(String value) => state = state.copyWith(gender: value);

  void setWantToMeet(String value) =>
      state = state.copyWith(wantToMeet: value);

  void toggleHereFor(String value) {
    final next = {...state.hereFor};
    if (!next.remove(value)) next.add(value);
    state = state.copyWith(hereFor: next);
  }

  /// Adds or removes an interest. Adding stops at
  /// [AppConstants.maxInterests].
  void toggleInterest(String value) {
    final next = {...state.interests};
    if (!next.remove(value)) {
      if (next.length >= AppConstants.maxInterests) return;
      next.add(value);
    }
    state = state.copyWith(interests: next);
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingController, OnboardingDraft>(
  OnboardingController.new,
);
