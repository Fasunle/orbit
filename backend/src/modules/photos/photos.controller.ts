import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiParam,
  ApiTags,
} from '@nestjs/swagger';

import { type AuthUser, CurrentUser } from '../../common/auth/auth.decorators';
import { ApiErrors, AUTHED } from '../../docs/error-response';
import { ConfirmUploadDto, PhotoResponse, ReorderPhotosDto, UploadSignatureResponse } from './photos.dto';
import { PhotosService } from './photos.service';

const photoId = ApiParam({ name: 'id', format: 'uuid', description: 'Photo id from the upload signature' });

@ApiTags('photos')
@ApiBearerAuth()
@Controller({ path: 'me/photos', version: '1' })
export class PhotosController {
  constructor(private readonly photos: PhotosService) {}

  @Post('upload-signature')
  @ApiOperation({
    summary: 'Reserve a photo slot and get a signed Cloudinary upload',
    description: [
      '1. Call this to reserve a photo and receive signed upload fields.',
      '2. POST the image as multipart/form-data to `upload.uploadUrl` with `file` plus every entry of `upload.fields`.',
      "3. Send Cloudinary's JSON response to `POST /v1/me/photos/{photoId}/confirm`.",
      '',
      'Accepted formats: JPEG, PNG, HEIC, WebP. Up to 6 photos; reservations expire at `upload.expiresAt`.',
    ].join('\n'),
  })
  @ApiCreatedResponse({ type: UploadSignatureResponse })
  @ApiErrors(...AUTHED, 'PHOTO_LIMIT_REACHED', 'RATE_LIMITED')
  createUploadSignature(@CurrentUser() user: AuthUser): Promise<UploadSignatureResponse> {
    return this.photos.createUploadSignature(user.id);
  }

  @Post(':id/confirm')
  @HttpCode(HttpStatus.OK)
  @photoId
  @ApiOperation({
    summary: 'Confirm a completed Cloudinary upload',
    description:
      'Forward the Cloudinary upload response as-is (unknown fields are ignored). The server verifies its ' +
      'signature, records the photo as `pending` and queues moderation. Repeating the same confirmation is safe.',
  })
  @ApiOkResponse({ type: PhotoResponse })
  @ApiErrors(...AUTHED, 'NOT_FOUND', 'UPLOAD_INVALID', 'CONFLICT')
  confirm(
    @CurrentUser() user: AuthUser,
    @Param('id', new ParseUUIDPipe({ version: '4' })) id: string,
    @Body() dto: ConfirmUploadDto,
  ): Promise<PhotoResponse> {
    return this.photos.confirmUpload(user.id, id, dto);
  }

  @Get()
  @ApiOperation({
    summary: 'List my photos',
    description: 'Uploaded photos in display order, including ones still in moderation. URLs are signed.',
  })
  @ApiOkResponse({ type: [PhotoResponse] })
  @ApiErrors(...AUTHED)
  list(@CurrentUser() user: AuthUser): Promise<PhotoResponse[]> {
    return this.photos.list(user.id);
  }

  @Put('order')
  @ApiOperation({ summary: 'Reorder my photos', description: 'Position 0 is the main photo.' })
  @ApiOkResponse({ type: [PhotoResponse] })
  @ApiErrors(...AUTHED)
  reorder(@CurrentUser() user: AuthUser, @Body() dto: ReorderPhotosDto): Promise<PhotoResponse[]> {
    return this.photos.reorder(user.id, dto.photoIds);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  @photoId
  @ApiOperation({
    summary: 'Delete a photo',
    description: 'Blocked when it would leave a live profile with fewer than 3 approved photos.',
  })
  @ApiNoContentResponse({ description: 'Deleted; the Cloudinary asset is removed in the background' })
  @ApiErrors(...AUTHED, 'NOT_FOUND', 'MIN_PHOTOS_REQUIRED')
  async remove(@CurrentUser() user: AuthUser, @Param('id', new ParseUUIDPipe({ version: '4' })) id: string) {
    await this.photos.remove(user.id, id);
  }
}
