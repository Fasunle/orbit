import { decideModeration } from './moderation';

const thresholds = { reject: 90, review: 60 };
const label = (name: string, confidence: number, parentName: string | null = null) => ({
  name,
  confidence,
  parentName,
});

describe('decideModeration', () => {
  it('approves a clean photo with a face', () => {
    expect(decideModeration([label('Smiling', 99)], 1, thresholds)).toEqual({
      status: 'approved',
      reason: null,
    });
  });

  it('rejects high-confidence explicit content, using the parent category in the reason', () => {
    expect(decideModeration([label('Exposed Genitalia', 97, 'Explicit Nudity')], 1, thresholds)).toEqual({
      status: 'rejected',
      reason: 'Not allowed: Explicit Nudity',
    });
  });

  it('sends borderline confidence to review', () => {
    expect(decideModeration([label('Graphic Violence Or Gore', 75)], 1, thresholds).status).toBe('in_review');
  });

  it('judges by the most confident blocked label', () => {
    const labels = [label('Violence', 65), label('Explicit', 95)];
    expect(decideModeration(labels, 1, thresholds).status).toBe('rejected');
  });

  it('ignores blocked labels below the review threshold', () => {
    expect(decideModeration([label('Explicit', 30)], 2, thresholds).status).toBe('approved');
  });

  it('sends photos without a face to review', () => {
    expect(decideModeration([], 0, thresholds)).toEqual({ status: 'in_review', reason: 'No face detected' });
  });
});
