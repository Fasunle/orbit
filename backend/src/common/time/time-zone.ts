/**
 * The only place in the codebase that does calendar arithmetic.
 *
 * Rules (enforced by ESLint outside this folder):
 * - An instant (`Date`) is a point in time. It is stored as `timestamptz` and returned as
 *   ISO 8601 UTC. Instants carry no time zone; never read a calendar field off them directly.
 * - A calendar date (`LocalDate`, `YYYY-MM-DD`) has no time. Dates of birth and per-day
 *   records (daily picks, daily limits) are local dates.
 * - Converting between the two always takes an IANA time zone, normally the user's
 *   (`users.time_zone`). "Today", "midnight" and "age" mean those things in that zone.
 *
 * Built on `Intl` (full ICU ships with Node), so DST and historical offsets are handled by
 * the tz database rather than by hand.
 */

/** A calendar date, `YYYY-MM-DD`. */
export type LocalDate = string;

/** Used when a user's zone is unknown. ORBIT launches in Nigeria (UTC+1, no DST). */
export const DEFAULT_TIME_ZONE = 'Africa/Lagos';

export interface ZonedDateTime {
  year: number;
  /** 1–12 */
  month: number;
  day: number;
  /** 0–23 */
  hour: number;
  minute: number;
  second: number;
  /** 0 = Sunday … 6 = Saturday */
  weekday: number;
}

const LOCAL_DATE = /^(\d{4})-(\d{2})-(\d{2})$/;
const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const HOUR_MS = 3_600_000;
const DAY_MS = 24 * HOUR_MS;

const formatters = new Map<string, Intl.DateTimeFormat>();
const zoneCache = new Map<string, string | null>();

function formatter(timeZone: string): Intl.DateTimeFormat {
  let f = formatters.get(timeZone);
  if (!f) {
    f = new Intl.DateTimeFormat('en-US', {
      timeZone,
      hourCycle: 'h23',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      weekday: 'short',
    });
    formatters.set(timeZone, f);
  }
  return f;
}

/**
 * Canonical IANA name (`africa/lagos` → `Africa/Lagos`), or null if `input` isn't a zone.
 * Fixed offsets such as `+01:00` are refused: they ignore DST, so they drift for half the
 * year in zones that observe it.
 */
export function normalizeTimeZone(input: unknown): string | null {
  if (typeof input !== 'string') return null;
  const key = input.trim();
  if (key.length === 0 || key.length > 64 || /^[+-]/.test(key)) return null;

  const cached = zoneCache.get(key);
  if (cached !== undefined) return cached;
  let resolved: string | null;
  try {
    resolved = new Intl.DateTimeFormat('en-US', { timeZone: key }).resolvedOptions().timeZone;
  } catch {
    resolved = null;
  }
  if (zoneCache.size < 1_000) zoneCache.set(key, resolved);
  return resolved;
}

export function isValidTimeZone(input: unknown): input is string {
  return normalizeTimeZone(input) !== null;
}

/** Wall-clock reading of `instant` in `timeZone`. */
export function zonedDateTime(instant: Date, timeZone: string): ZonedDateTime {
  const parts: Record<string, string> = {};
  for (const p of formatter(timeZone).formatToParts(instant)) parts[p.type] = p.value;
  return {
    year: Number(parts.year),
    month: Number(parts.month),
    day: Number(parts.day),
    hour: Number(parts.hour),
    minute: Number(parts.minute),
    second: Number(parts.second),
    weekday: WEEKDAYS.indexOf(parts.weekday ?? ''),
  };
}

/** The calendar date `instant` falls on in `timeZone`. */
export function localDate(instant: Date, timeZone: string): LocalDate {
  const z = zonedDateTime(instant, timeZone);
  return formatLocalDate(z.year, z.month, z.day);
}

/** UTC offset of `timeZone` at `instant`, in minutes (Lagos: +60). */
export function utcOffsetMinutes(instant: Date, timeZone: string): number {
  const z = zonedDateTime(instant, timeZone);
  const wall = Date.UTC(z.year, z.month - 1, z.day, z.hour, z.minute, z.second);
  return Math.round((wall - Math.floor(instant.getTime() / 1000) * 1000) / 60_000);
}

/** True for real calendar dates in `YYYY-MM-DD` form (rejects `2023-02-30`). */
export function isLocalDate(value: unknown): value is LocalDate {
  if (typeof value !== 'string') return false;
  const m = LOCAL_DATE.exec(value);
  if (!m) return false;
  const [y, mo, d] = [Number(m[1]), Number(m[2]), Number(m[3])];
  const probe = new Date(Date.UTC(y, mo - 1, d));
  return probe.getUTCFullYear() === y && probe.getUTCMonth() === mo - 1 && probe.getUTCDate() === d;
}

export function parseLocalDate(value: LocalDate): { year: number; month: number; day: number } {
  if (!isLocalDate(value)) throw new RangeError(`Not a calendar date: ${String(value)}`);
  const [year, month, day] = value.split('-').map(Number) as [number, number, number];
  return { year, month, day };
}

/** Calendar arithmetic: `addDays('2026-02-28', 1)` → `'2026-03-01'`. */
export function addDays(date: LocalDate, days: number): LocalDate {
  const { year, month, day } = parseLocalDate(date);
  const d = new Date(Date.UTC(year, month - 1, day) + days * DAY_MS);
  return formatLocalDate(d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate());
}

/** Calendar arithmetic on years. 29 February becomes 28 February in non-leap years. */
export function addYears(date: LocalDate, years: number): LocalDate {
  const { year, month, day } = parseLocalDate(date);
  const target = year + years;
  const lastDay = new Date(Date.UTC(target, month, 0)).getUTCDate();
  return formatLocalDate(target, month, Math.min(day, lastDay));
}

/** Whole days from `from` to `to` (negative if `to` is earlier). */
export function daysBetween(from: LocalDate, to: LocalDate): number {
  const a = parseLocalDate(from);
  const b = parseLocalDate(to);
  return Math.round((Date.UTC(b.year, b.month - 1, b.day) - Date.UTC(a.year, a.month - 1, a.day)) / DAY_MS);
}

/**
 * Completed years of life on calendar date `on`. Someone born on 29 February turns a year
 * older on 1 March in non-leap years.
 */
export function ageOn(dateOfBirth: LocalDate, on: LocalDate): number {
  const born = parseLocalDate(dateOfBirth);
  const today = parseLocalDate(on);
  let age = today.year - born.year;
  if (today.month < born.month || (today.month === born.month && today.day < born.day)) age -= 1;
  return age;
}

/** Age right now for someone living in `timeZone`. */
export function ageAt(dateOfBirth: LocalDate, instant: Date, timeZone: string): number {
  return ageOn(dateOfBirth, localDate(instant, timeZone));
}

/**
 * The instant at which `date` begins in `timeZone`. Usually local midnight; in zones where a
 * DST change skips midnight it is the first instant that exists on that date.
 */
export function startOfDay(date: LocalDate, timeZone: string): Date {
  const { year, month, day } = parseLocalDate(date);
  const wall = Date.UTC(year, month - 1, day);
  // Two passes converge for every zone; the offset at the answer can differ from the guess.
  let t = wall - utcOffsetMinutes(new Date(wall), timeZone) * 60_000;
  t = wall - utcOffsetMinutes(new Date(t), timeZone) * 60_000;

  const isStart = (ms: number) =>
    localDate(new Date(ms), timeZone) === date && localDate(new Date(ms - 1), timeZone) < date;
  if (isStart(t)) return new Date(t);

  // Midnight fell in a DST gap: binary search the first instant on `date` near the guess.
  let lo = t - 3 * HOUR_MS;
  let hi = t + 3 * HOUR_MS;
  while (hi - lo > 1) {
    const mid = Math.floor((lo + hi) / 2);
    if (localDate(new Date(mid), timeZone) >= date) hi = mid;
    else lo = mid;
  }
  return new Date(hi);
}

/** `[start, end)` of `date` in `timeZone`, for "today" queries against `timestamptz` columns. */
export function dayRange(date: LocalDate, timeZone: string): { start: Date; end: Date } {
  return { start: startOfDay(date, timeZone), end: startOfDay(addDays(date, 1), timeZone) };
}

function formatLocalDate(year: number, month: number, day: number): LocalDate {
  return `${String(year).padStart(4, '0')}-${String(month).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
}
