import { Global, Injectable, Module } from '@nestjs/common';

import { AppConfig } from '../../config/app-config';
import {
  addDays,
  ageOn,
  dayRange,
  type LocalDate,
  localDate,
  normalizeTimeZone,
  startOfDay,
  zonedDateTime,
  type ZonedDateTime,
} from './time-zone';

/**
 * The app's clock plus "what does this instant mean for this user". Inject it wherever a
 * calendar concept is needed (age, today, midnight, daily limits) and pass the user's
 * `timeZone`. Tests can replace `now()` to freeze time.
 */
@Injectable()
export class TimeService {
  readonly defaultTimeZone: string;

  constructor(config: AppConfig) {
    this.defaultTimeZone = config.get('DEFAULT_TIME_ZONE');
  }

  now(): Date {
    return new Date();
  }

  /** A valid canonical zone: `timeZone` if usable, otherwise the default. */
  zone(timeZone?: string | null): string {
    return normalizeTimeZone(timeZone) ?? this.defaultTimeZone;
  }

  /** The user's current calendar date. */
  today(timeZone?: string | null): LocalDate {
    return localDate(this.now(), this.zone(timeZone));
  }

  /** The user's current wall-clock time (quiet hours, "good morning" pushes). */
  wallClock(timeZone?: string | null): ZonedDateTime {
    return zonedDateTime(this.now(), this.zone(timeZone));
  }

  /** Completed years of life today, where the user is. */
  ageOf(dateOfBirth: LocalDate, timeZone?: string | null): number {
    return ageOn(dateOfBirth, this.today(timeZone));
  }

  /** `[start, end)` of the user's today, for per-day queries on `timestamptz` columns. */
  todayRange(timeZone?: string | null): { date: LocalDate; start: Date; end: Date } {
    const zone = this.zone(timeZone);
    const date = localDate(this.now(), zone);
    return { date, ...dayRange(date, zone) };
  }

  /** When the user's next day starts (TTL for daily counters and caches). */
  nextMidnight(timeZone?: string | null): Date {
    const zone = this.zone(timeZone);
    return startOfDay(addDays(localDate(this.now(), zone), 1), zone);
  }
}

@Global()
@Module({ providers: [TimeService], exports: [TimeService] })
export class TimeModule {}
