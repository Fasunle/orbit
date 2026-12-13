import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Max,
  Min,
} from 'class-validator';

import { AllowUnknownFields } from '../../common/http/validation';
import type { PhotoStatus } from '../../database/models';
import { ALLOWED_IMAGE_FORMATS } from '../../integrations/media/media.provider';

export class UploadTicket {
  /** Cloudinary upload endpoint. POST multipart/form-data: the image as `file` plus every entry of `fields`. */
  @ApiProperty({ example: 'https://api.cloudinary.com/v1_1/orbit/image/upload' })
  uploadUrl!: string;

  /** Signed upload parameters. Send them exactly as given; changing any value invalidates the signature. */
  @ApiProperty({
    type: 'object',
    additionalProperties: { type: 'string' },
    example: {
      public_id: 'orbit/production/users/3f1c.../profile/9b2e...',
      timestamp: '1765650000',
      type: 'authenticated',
      overwrite: 'false',
      allowed_formats: 'jpg,jpeg,png,heic,webp',
      api_key: '123456789012345',
      signature: '5f2b...',
    },
  })
  fields!: Record<string, string>;

  /** After this time, request a new signature. */
  expiresAt!: Date;
}

export class UploadSignatureResponse {
  /** Reserved photo id. Confirm with `POST /v1/me/photos/{photoId}/confirm` after the upload. */
  @ApiProperty({ format: 'uuid' })
  photoId!: string;

  @ApiProperty({ type: UploadTicket })
  upload!: UploadTicket;

  /** Largest file the server will accept, in bytes. */
  maxBytes!: number;
}

/**
 * Fields from Cloudinary's upload response, forwarded unchanged by the client. The server
 * verifies `signature` against (`public_id`, `version`) with the API secret, so these values
 * cannot be forged; image URLs are always built by the server, never taken from the client.
 * Other fields of the Cloudinary response (secure_url, etag, tags...) are accepted and ignored.
 */
@AllowUnknownFields()
export class ConfirmUploadDto {
  @ApiProperty({
    description: 'Cloudinary `public_id`',
    example: 'orbit/production/users/3f1c.../profile/9b2e...',
  })
  @IsString()
  @Length(1, 255)
  public_id!: string;

  @ApiProperty({ description: 'Cloudinary `version`', example: 1765650123 })
  @IsInt()
  @Min(1)
  version!: number;

  @ApiProperty({ description: 'Cloudinary response `signature`', example: 'a1b2c3d4e5f6...' })
  @IsString()
  @Length(40, 64)
  signature!: string;

  @ApiProperty({ description: 'File size in bytes', example: 482113 })
  @IsInt()
  @Min(1)
  bytes!: number;

  @ApiProperty({ enum: ALLOWED_IMAGE_FORMATS, example: 'jpg' })
  @IsIn(ALLOWED_IMAGE_FORMATS)
  format!: string;

  @ApiProperty({ example: 1080 })
  @IsInt()
  @Min(1)
  @Max(20_000)
  width!: number;

  @ApiProperty({ example: 1350 })
  @IsInt()
  @Min(1)
  @Max(20_000)
  height!: number;

  @ApiPropertyOptional({ description: 'Cloudinary `asset_id`' })
  @IsOptional()
  @IsString()
  @Length(1, 64)
  asset_id?: string;

  @ApiPropertyOptional({ enum: ['image'], description: 'Cloudinary `resource_type`; must be image' })
  @IsOptional()
  @IsIn(['image'])
  resource_type?: string;
}

export class PhotoUrls {
  /** 1080x1350, face-centred. Signed delivery URL. */
  display!: string;
  /** 240x240 face crop. Signed delivery URL. */
  thumb!: string;
}

export class PhotoResponse {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ enum: ['pending', 'approved', 'rejected', 'in_review'] })
  status!: PhotoStatus;

  /** 0 is the main photo. */
  position!: number | null;

  @ApiProperty({ type: PhotoUrls })
  urls!: PhotoUrls;

  width!: number | null;
  height!: number | null;
  format!: string | null;
  sizeBytes!: number | null;
  /** Why moderation rejected or flagged the photo. */
  rejectionReason!: string | null;
  createdAt!: Date;
}

export class ReorderPhotosDto {
  /** Every uploaded profile photo id, in the new order. Index 0 becomes the main photo. */
  @ApiProperty({ type: [String], format: 'uuid' })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(12)
  @ArrayUnique()
  @IsUUID('4', { each: true })
  photoIds!: string[];
}
