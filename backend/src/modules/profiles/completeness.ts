export interface CompletenessInput {
  firstName: string | null;
  sex: string | null;
  seeking: string[];
  intent: string | null;
  bio: string | null;
  interestCount: number;
  approvedPhotoCount: number;
}

/** Profile completeness 0..100, used in ranking (weight 0.2) and the app's progress bar. */
export function profileCompleteness(p: CompletenessInput): number {
  let score = 0;
  if (p.firstName) score += 10;
  if (p.sex) score += 10;
  if (p.seeking.length > 0) score += 10;
  if (p.intent) score += 10;
  if (p.bio && p.bio.length >= 20) score += 15;
  score += Math.min(p.interestCount, 5) * 3; // up to 15
  score += Math.min(p.approvedPhotoCount, 6) * 5; // up to 30
  return Math.min(100, score);
}
