import { BullModule } from '@nestjs/bullmq';
import { Module } from '@nestjs/common';

import { ProfilesModule } from '../profiles/profiles.module';
import { MEDIA_QUEUE, MediaJobs } from './media.jobs';
import { MediaProcessor } from './media.processor';
import { PhotoModerationService } from './photo-moderation.service';
import { PhotosController } from './photos.controller';
import { PhotosService } from './photos.service';

@Module({
  imports: [ProfilesModule, BullModule.registerQueue({ name: MEDIA_QUEUE })],
  controllers: [PhotosController],
  providers: [PhotosService, PhotoModerationService, MediaJobs, MediaProcessor],
  exports: [PhotosService],
})
export class PhotosModule {}
