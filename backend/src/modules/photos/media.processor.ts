import { Processor, WorkerHost } from '@nestjs/bullmq';
import { Logger, type OnApplicationBootstrap } from '@nestjs/common';
import type { Job } from 'bullmq';

import { AppConfig } from '../../config/app-config';
import { MediaProvider } from '../../integrations/media/media.provider';
import { MEDIA_QUEUE, type MediaJob } from './media.jobs';
import { PhotoModerationService } from './photo-moderation.service';

/**
 * Worker for the media queue. Created with `autorun: false` and started only when
 * `QUEUE_WORKERS_ENABLED=true`, so API-only instances can skip background work.
 */
@Processor(MEDIA_QUEUE, { autorun: false, concurrency: 4 })
export class MediaProcessor extends WorkerHost implements OnApplicationBootstrap {
  private readonly logger = new Logger(MediaProcessor.name);

  constructor(
    private readonly config: AppConfig,
    private readonly moderation: PhotoModerationService,
    private readonly media: MediaProvider,
  ) {
    super();
  }

  onApplicationBootstrap(): void {
    if (!this.config.get('QUEUE_WORKERS_ENABLED')) return;
    this.worker.run().catch((err: unknown) => this.logger.error(`media worker stopped: ${String(err)}`));
  }

  async process(job: Job<MediaJob['data'], unknown, MediaJob['name']>): Promise<unknown> {
    switch (job.name) {
      case 'moderate-photo':
        return this.moderation.moderate((job.data as { photoId: string }).photoId);
      case 'destroy-asset':
        await this.media.destroy((job.data as { publicId: string }).publicId);
        return { destroyed: true };
      default:
        throw new Error(`Unknown media job ${String(job.name)}`);
    }
  }
}
