import type { ModerationLabel } from '../../integrations/face/face.provider';
import type { PhotoStatus } from '../../database/models';

/** Rekognition top-level categories we never allow (names across label taxonomy v6 and v7). */
const BLOCKED_CATEGORIES = new Set([
  'Explicit Nudity',
  'Explicit',
  'Graphic Violence Or Gore',
  'Graphic Violence',
  'Violence',
  'Visually Disturbing',
]);

export interface ModerationThresholds {
  /** Confidence at or above which a blocked label rejects the photo outright. */
  reject: number;
  /** Confidence at or above which a blocked label sends the photo to human review. */
  review: number;
}

export interface ModerationDecision {
  status: Extract<PhotoStatus, 'approved' | 'rejected' | 'in_review'>;
  reason: string | null;
}

/**
 * Pure moderation policy (spec 3.3): reject explicit nudity and graphic violence, send
 * borderline confidence and photos without a face to the human queue, approve the rest.
 */
export function decideModeration(
  labels: ModerationLabel[],
  faceCount: number,
  thresholds: ModerationThresholds,
): ModerationDecision {
  const blocked = labels.filter(
    (l) => BLOCKED_CATEGORIES.has(l.name) || BLOCKED_CATEGORIES.has(l.parentName ?? ''),
  );
  const worst = blocked.reduce<ModerationLabel | null>(
    (a, b) => (a && a.confidence >= b.confidence ? a : b),
    null,
  );

  if (worst && worst.confidence >= thresholds.reject) {
    return { status: 'rejected', reason: `Not allowed: ${worst.parentName ?? worst.name}` };
  }
  if (worst && worst.confidence >= thresholds.review) {
    return { status: 'in_review', reason: `Possible ${worst.parentName ?? worst.name}` };
  }
  if (faceCount < 1) return { status: 'in_review', reason: 'No face detected' };
  return { status: 'approved', reason: null };
}
