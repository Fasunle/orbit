import { Module } from '@nestjs/common';

import { InterestsController, MeProfileController } from './profiles.controller';
import { ProfilesService } from './profiles.service';

@Module({
  controllers: [MeProfileController, InterestsController],
  providers: [ProfilesService],
  exports: [ProfilesService],
})
export class ProfilesModule {}
