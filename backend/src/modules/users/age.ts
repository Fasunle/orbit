/** Whole years between an ISO date of birth (YYYY-MM-DD) and `at`, in UTC. */
export function ageOn(dateOfBirth: string, at: Date = new Date()): number {
  const [y, m, d] = dateOfBirth.split('-').map(Number) as [number, number, number];
  let age = at.getUTCFullYear() - y;
  const beforeBirthday = at.getUTCMonth() + 1 < m || (at.getUTCMonth() + 1 === m && at.getUTCDate() < d);
  if (beforeBirthday) age -= 1;
  return age;
}

export const MIN_AGE = 18;
export const MAX_AGE = 99;
