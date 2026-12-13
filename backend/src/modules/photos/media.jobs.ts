import { InjectQueue } from '@nestjs/bullmq';
import { Injectable } from '@nestjs/common';
import type { Queue } from 'bullmq';

export const MEDIA_QUEUE = 'media';

export type MediaJob =
  | { name: 'moderate-photo'; data: { photoId: string } }
  | { name: 'destroy-asset'; data: { publicId: string } };

/** Typed producer for the media queue. */
@Injectable()
export class MediaJobs {
  constructor(@InjectQueue(MEDIA_QUEUE) private readonly queue: Queue) {}

  /** De-duplicated per photo: confirming twice never moderates twice. */
  async moderatePhoto(photoId: string): Promise<void> {
    await this.queue.add('moderate-photo', { photoId }, { jobId: `moderate-${photoId}` });
  }

  async destroyAsset(publicId: string): Promise<void> {
    await this.queue.add(
      'destroy-asset',
      { publicId },
      { jobId: `destroy-${publicId.replace(/[/:]/g, '_')}` },
    );
  }
}
