import { ageOn } from './age';

describe('ageOn', () => {
  const at = new Date('2026-12-13T12:00:00Z');

  it('counts a birthday today as a full year', () => {
    expect(ageOn('2008-12-13', at)).toBe(18);
  });

  it('is one less the day before the birthday', () => {
    expect(ageOn('2008-12-14', at)).toBe(17);
  });

  it('handles 29 February births', () => {
    expect(ageOn('2004-02-29', new Date('2022-02-28T00:00:00Z'))).toBe(17);
    expect(ageOn('2004-02-29', new Date('2022-03-01T00:00:00Z'))).toBe(18);
  });
});
