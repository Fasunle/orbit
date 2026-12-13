import { Injectable } from '@nestjs/common';

export interface ModerationLabel {
  name: string;
  parentName: string | null;
  confidence: number;
}

export interface LivenessResult {
  status: 'succeeded' | 'failed' | 'in_progress' | 'expired';
  confidence: number;
  /** Storage key of the reference image captured during the session. */
  referenceImageKey: string | null;
}

/** Image moderation, face detection and Face Liveness (AWS Rekognition). Chosen by `FACE_PROVIDER`. */
export abstract class FaceProvider {
  abstract detectModerationLabels(image: Buffer): Promise<ModerationLabel[]>;
  abstract countFaces(image: Buffer): Promise<number>;
  abstract createLivenessSession(userId: string): Promise<{ sessionId: string }>;
  abstract getLivenessResult(sessionId: string): Promise<LivenessResult>;
  /** Similarity 0..100 of the best face match, or 0 if no face matched. */
  abstract compareFaces(source: Buffer, target: Buffer): Promise<number>;
}

/** Approves everything with high confidence. Tests can override fields to simulate failures. */
@Injectable()
export class FakeFaceProvider extends FaceProvider {
  labels: ModerationLabel[] = [];
  faces = 1;
  livenessConfidence = 99;
  similarity = 99;

  detectModerationLabels(): Promise<ModerationLabel[]> {
    return Promise.resolve(this.labels);
  }

  countFaces(): Promise<number> {
    return Promise.resolve(this.faces);
  }

  createLivenessSession(userId: string): Promise<{ sessionId: string }> {
    return Promise.resolve({ sessionId: `fake-liveness-${userId}-${Date.now()}` });
  }

  getLivenessResult(sessionId: string): Promise<LivenessResult> {
    return Promise.resolve({
      status: 'succeeded',
      confidence: this.livenessConfidence,
      referenceImageKey: `selfies/${sessionId}.jpg`,
    });
  }

  compareFaces(): Promise<number> {
    return Promise.resolve(this.similarity);
  }
}
