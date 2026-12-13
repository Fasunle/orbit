import { Body, Controller, Get, Header, Patch, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';

import { type AuthUser, CurrentUser, Public } from '../../common/auth/auth.decorators';
import {
  InterestDto,
  PreferencesDto,
  ProfileResponse,
  SetInterestsDto,
  UpdateProfileDto,
} from './profiles.dto';
import { ProfilesService } from './profiles.service';

@ApiTags('profile')
@ApiBearerAuth()
@Controller({ path: 'me', version: '1' })
export class MeProfileController {
  constructor(private readonly profiles: ProfilesService) {}

  @Get('profile')
  get(@CurrentUser() user: AuthUser): Promise<ProfileResponse> {
    return this.profiles.getMine(user.id);
  }

  /** Partial update. Religion and nationality are encrypted and only shown to others when their switch is on. */
  @Patch('profile')
  update(@CurrentUser() user: AuthUser, @Body() dto: UpdateProfileDto): Promise<ProfileResponse> {
    return this.profiles.update(user.id, dto);
  }

  /** Replaces the user's interests (3 to 10). */
  @Put('interests')
  setInterests(@CurrentUser() user: AuthUser, @Body() dto: SetInterestsDto): Promise<InterestDto[]> {
    return this.profiles.setInterests(user.id, dto);
  }

  @Get('preferences')
  getPreferences(@CurrentUser() user: AuthUser): Promise<PreferencesDto> {
    return this.profiles.getPreferences(user.id);
  }

  @Put('preferences')
  setPreferences(@CurrentUser() user: AuthUser, @Body() dto: PreferencesDto): Promise<PreferencesDto> {
    return this.profiles.setPreferences(user.id, dto);
  }
}

@ApiTags('profile')
@Controller({ path: 'interests', version: '1' })
export class InterestsController {
  constructor(private readonly profiles: ProfilesService) {}

  /** Interest catalogue. Public and cacheable. */
  @Public()
  @Get()
  @Header('Cache-Control', 'public, max-age=300')
  list(): Promise<InterestDto[]> {
    return this.profiles.listInterests();
  }
}
