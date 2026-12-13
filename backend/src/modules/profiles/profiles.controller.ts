import { Body, Controller, Get, Header, Patch, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';

import { type AuthUser, CurrentUser, Public } from '../../common/auth/auth.decorators';
import { ApiErrors, AUTHED } from '../../docs/error-response';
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
  @ApiOperation({
    summary: 'Get my profile',
    description: 'Includes religion and nationality (decrypted) and whether each is shown to others.',
  })
  @ApiOkResponse({ type: ProfileResponse })
  @ApiErrors(...AUTHED, 'NOT_FOUND')
  get(@CurrentUser() user: AuthUser): Promise<ProfileResponse> {
    return this.profiles.getMine(user.id);
  }

  @Patch('profile')
  @ApiOperation({
    summary: 'Update my profile',
    description:
      'Partial update: send only the fields to change. Religion and nationality are encrypted at rest and ' +
      'shown to others only when `showReligion` / `showNationality` is true (default false). Date of birth ' +
      'cannot be changed.',
  })
  @ApiOkResponse({ type: ProfileResponse })
  @ApiErrors(...AUTHED, 'NOT_FOUND', 'IMMUTABLE_FIELD')
  update(@CurrentUser() user: AuthUser, @Body() dto: UpdateProfileDto): Promise<ProfileResponse> {
    return this.profiles.update(user.id, dto);
  }

  @Put('interests')
  @ApiOperation({
    summary: 'Replace my interests',
    description: 'Between 3 and 10 ids from `GET /v1/interests`.',
  })
  @ApiOkResponse({ type: [InterestDto] })
  @ApiErrors(...AUTHED)
  setInterests(@CurrentUser() user: AuthUser, @Body() dto: SetInterestsDto): Promise<InterestDto[]> {
    return this.profiles.setInterests(user.id, dto);
  }

  @Get('preferences')
  @ApiOperation({ summary: 'Get my discovery preferences' })
  @ApiOkResponse({ type: PreferencesDto })
  @ApiErrors(...AUTHED, 'NOT_FOUND')
  getPreferences(@CurrentUser() user: AuthUser): Promise<PreferencesDto> {
    return this.profiles.getPreferences(user.id);
  }

  @Put('preferences')
  @ApiOperation({
    summary: 'Replace my discovery preferences',
    description:
      'Religion and nationality filters only match people who chose to show that field. Empty lists mean any.',
  })
  @ApiOkResponse({ type: PreferencesDto })
  @ApiErrors(...AUTHED)
  setPreferences(@CurrentUser() user: AuthUser, @Body() dto: PreferencesDto): Promise<PreferencesDto> {
    return this.profiles.setPreferences(user.id, dto);
  }
}

@ApiTags('profile')
@Controller({ path: 'interests', version: '1' })
export class InterestsController {
  constructor(private readonly profiles: ProfilesService) {}

  @Public()
  @Get()
  @Header('Cache-Control', 'public, max-age=300')
  @ApiOperation({ summary: 'Interest catalogue', description: 'Public and cacheable for 5 minutes.' })
  @ApiOkResponse({ type: [InterestDto] })
  list(): Promise<InterestDto[]> {
    return this.profiles.listInterests();
  }
}
