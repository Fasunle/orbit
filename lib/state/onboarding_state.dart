import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/constants/app_constants.dart';
import '../data/mock_data.dart';
import '../models/models.dart';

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

  /// Everything the basics step needs before it can be saved.
  bool basicsComplete(DateTime today) =>
      firstName.trim().isNotEmpty &&
      ageOn(birthday, today) >= 18 &&
      gender.isNotEmpty &&
      wantToMeet.isNotEmpty &&
      hereFor.isNotEmpty;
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
  /// The session resets this on sign-out and calls [prefillFrom] on
  /// sign-in, so the draft never depends on the session itself.
  @override
  OnboardingDraft build() {
    if (ref.read(appConfigProvider).useMockBackend) {
      return OnboardingDraft(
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
    }

    // Real accounts start blank.
    final today = DateTime.now();
    return OnboardingDraft(
      firstName: '',
      birthday: DateTime(today.year - 25, today.month, 1),
      gender: '',
      wantToMeet: '',
      hereFor: const {},
      interests: const {},
    );
  }

  /// Fills blank fields from what the account already saved, for people
  /// who return mid sign-up.
  void prefillFrom(UserProfile user) => state = state.copyWith(
        firstName: state.firstName.isEmpty ? user.firstName : null,
        interests: state.interests.isEmpty ? {...user.interests} : null,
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
