import type { AppConfig } from '../../config/app-config';
import { TimeService } from './time.service';

function makeService(now: string, defaultZone = 'Africa/Lagos'): TimeService {
  const service = new TimeService({ get: () => defaultZone } as unknown as AppConfig);
  service.now = () => new Date(now);
  return service;
}

describe('TimeService', () => {
  // 23:30 UTC on 19 December: already the 20th in Lagos.
  const time = makeService('2026-12-19T23:30:00Z');

  it('falls back to the default zone for missing or invalid zones', () => {
    expect(time.zone(undefined)).toBe('Africa/Lagos');
    expect(time.zone(null)).toBe('Africa/Lagos');
    expect(time.zone('+01:00')).toBe('Africa/Lagos');
    expect(time.zone('Not/AZone')).toBe('Africa/Lagos');
    expect(time.zone('europe/london')).toBe('Europe/London');
  });

  it("returns the user's today", () => {
    expect(time.today()).toBe('2026-12-20');
    expect(time.today('UTC')).toBe('2026-12-19');
    expect(time.today('America/New_York')).toBe('2026-12-19');
  });

  it('ages users from local midnight', () => {
    expect(time.ageOf('2008-12-20', 'Africa/Lagos')).toBe(18);
    expect(time.ageOf('2008-12-20', 'UTC')).toBe(17);
  });

  it("gives today's range and the next midnight in the user's zone", () => {
    const range = time.todayRange('Africa/Lagos');
    expect(range.date).toBe('2026-12-20');
    expect(range.start.toISOString()).toBe('2026-12-19T23:00:00.000Z');
    expect(range.end.toISOString()).toBe('2026-12-20T23:00:00.000Z');
    expect(time.nextMidnight('Africa/Lagos').toISOString()).toBe('2026-12-20T23:00:00.000Z');
  });

  it('reads the wall clock', () => {
    expect(time.wallClock('Africa/Lagos')).toMatchObject({ day: 20, hour: 0, minute: 30, weekday: 0 });
  });
});
