import { profileCompleteness } from './completeness';

describe('profileCompleteness', () => {
  const empty = {
    firstName: null,
    sex: null,
    seeking: [],
    intent: null,
    bio: null,
    interestCount: 0,
    approvedPhotoCount: 0,
  };

  it('is 0 for an empty profile', () => {
    expect(profileCompleteness(empty)).toBe(0);
  });

  it('is 100 for a full profile', () => {
    expect(
      profileCompleteness({
        firstName: 'Ada',
        sex: 'female',
        seeking: ['male'],
        intent: 'dating',
        bio: 'Product designer who loves jollof and long walks.',
        interestCount: 8,
        approvedPhotoCount: 6,
      }),
    ).toBe(100);
  });

  it('ignores very short bios', () => {
    expect(profileCompleteness({ ...empty, bio: 'hi' })).toBe(0);
  });
});
