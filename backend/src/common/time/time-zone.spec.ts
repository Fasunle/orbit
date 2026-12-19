import {
  addDays,
  addYears,
  ageAt,
  ageOn,
  dayRange,
  daysBetween,
  isLocalDate,
  localDate,
  normalizeTimeZone,
  startOfDay,
  utcOffsetMinutes,
} from './time-zone';

const HOUR = 3_600_000;

describe('normalizeTimeZone', () => {
  it('canonicalises IANA names', () => {
    expect(normalizeTimeZone('Africa/Lagos')).toBe('Africa/Lagos');
    expect(normalizeTimeZone(' africa/lagos ')).toBe('Africa/Lagos');
    expect(normalizeTimeZone('UTC')).toBe('UTC');
  });

  it('refuses fixed offsets, unknown zones and non-strings', () => {
    expect(normalizeTimeZone('+01:00')).toBeNull();
    expect(normalizeTimeZone('-05:00')).toBeNull();
    expect(normalizeTimeZone('Mars/Phobos')).toBeNull();
    expect(normalizeTimeZone('')).toBeNull();
    expect(normalizeTimeZone('x'.repeat(65))).toBeNull();
    expect(normalizeTimeZone(undefined)).toBeNull();
    expect(normalizeTimeZone(60)).toBeNull();
  });
});

describe('isLocalDate', () => {
  it('accepts real calendar dates only', () => {
    expect(isLocalDate('2024-02-29')).toBe(true);
    expect(isLocalDate('2023-02-29')).toBe(false);
    expect(isLocalDate('2023-02-30')).toBe(false);
    expect(isLocalDate('2023-13-01')).toBe(false);
    expect(isLocalDate('2023-1-01')).toBe(false);
    expect(isLocalDate('2023-01-01T00:00:00Z')).toBe(false);
    expect(isLocalDate(20230101)).toBe(false);
  });
});

describe('calendar arithmetic', () => {
  it('adds days across month and year ends', () => {
    expect(addDays('2026-02-28', 1)).toBe('2026-03-01');
    expect(addDays('2028-02-28', 1)).toBe('2028-02-29');
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01');
    expect(addDays('2026-01-01', -1)).toBe('2025-12-31');
  });

  it('clamps 29 February when adding years', () => {
    expect(addYears('2024-02-29', 1)).toBe('2025-02-28');
    expect(addYears('2024-02-29', 4)).toBe('2028-02-29');
  });

  it('counts whole days between dates', () => {
    expect(daysBetween('2026-01-01', '2026-12-31')).toBe(364);
    expect(daysBetween('2026-03-01', '2026-02-28')).toBe(-1);
  });
});

describe('ageOn', () => {
  it('counts a birthday today as a full year', () => {
    expect(ageOn('2008-12-13', '2026-12-13')).toBe(18);
  });

  it('is one less the day before the birthday', () => {
    expect(ageOn('2008-12-14', '2026-12-13')).toBe(17);
  });

  it('ages 29 February births on 1 March in non-leap years', () => {
    expect(ageOn('2004-02-29', '2022-02-28')).toBe(17);
    expect(ageOn('2004-02-29', '2022-03-01')).toBe(18);
  });
});

describe('zoned conversions', () => {
  // 23:30 UTC on 19 December is already 00:30 on the 20th in Lagos (UTC+1).
  const lateEvening = new Date('2026-12-19T23:30:00Z');

  it('reads the calendar date in the given zone', () => {
    expect(localDate(lateEvening, 'UTC')).toBe('2026-12-19');
    expect(localDate(lateEvening, 'Africa/Lagos')).toBe('2026-12-20');
  });

  it('works out age where the user is, not in UTC', () => {
    expect(ageAt('2008-12-20', lateEvening, 'Africa/Lagos')).toBe(18);
    expect(ageAt('2008-12-20', lateEvening, 'UTC')).toBe(17);
  });

  it('reports UTC offsets, including DST', () => {
    expect(utcOffsetMinutes(lateEvening, 'Africa/Lagos')).toBe(60);
    expect(utcOffsetMinutes(new Date('2026-01-15T12:00:00Z'), 'America/New_York')).toBe(-300);
    expect(utcOffsetMinutes(new Date('2026-07-15T12:00:00Z'), 'America/New_York')).toBe(-240);
    expect(utcOffsetMinutes(new Date('2026-07-15T12:00:00Z'), 'Asia/Kolkata')).toBe(330);
  });
});

describe('startOfDay / dayRange', () => {
  it('finds local midnight', () => {
    expect(startOfDay('2026-12-20', 'Africa/Lagos').toISOString()).toBe('2026-12-19T23:00:00.000Z');
    expect(startOfDay('2026-12-20', 'UTC').toISOString()).toBe('2026-12-20T00:00:00.000Z');
    expect(startOfDay('2026-07-01', 'Asia/Kolkata').toISOString()).toBe('2026-06-30T18:30:00.000Z');
  });

  it('gives 23- and 25-hour days across DST changes', () => {
    const spring = dayRange('2026-03-08', 'America/New_York');
    expect(spring.start.toISOString()).toBe('2026-03-08T05:00:00.000Z');
    expect(spring.end.getTime() - spring.start.getTime()).toBe(23 * HOUR);

    const autumn = dayRange('2026-11-01', 'America/New_York');
    expect(autumn.start.toISOString()).toBe('2026-11-01T04:00:00.000Z');
    expect(autumn.end.getTime() - autumn.start.getTime()).toBe(25 * HOUR);
  });

  it('returns the first existing instant when DST skips midnight', () => {
    // Chile springs forward at local midnight: 00:00 -04 becomes 01:00 -03.
    const start = startOfDay('2026-09-06', 'America/Santiago');
    expect(start.toISOString()).toBe('2026-09-06T04:00:00.000Z');
    expect(localDate(start, 'America/Santiago')).toBe('2026-09-06');
    expect(localDate(new Date(start.getTime() - 1), 'America/Santiago')).toBe('2026-09-05');
  });
});
