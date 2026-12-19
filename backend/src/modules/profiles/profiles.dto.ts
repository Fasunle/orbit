import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Length,
  Matches,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';

import { INTENTS, type Intent, SEXES, type Sex } from '../../database/models';
import { NATIONALITY_PATTERN, RELIGIONS, type Religion } from './vocabulary';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);
const upper = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim().toUpperCase() : value;

export class UpdateProfileDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @Length(1, 40)
  firstName?: string;

  @ApiPropertyOptional({ enum: SEXES })
  @IsOptional()
  @IsIn(SEXES)
  sex?: Sex;

  @ApiPropertyOptional({ enum: SEXES, isArray: true })
  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMinSize(1)
  @IsIn(SEXES, { each: true })
  seeking?: Sex[];

  @ApiPropertyOptional({ enum: INTENTS })
  @IsOptional()
  @IsIn(INTENTS)
  intent?: Intent;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(300)
  bio?: string;

  /** Set to null to clear. */
  @ApiPropertyOptional({ enum: RELIGIONS, nullable: true })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsIn(RELIGIONS)
  religion?: Religion | null;

  /** ISO 3166-1 alpha-2, e.g. NG. Set to null to clear. */
  @ApiPropertyOptional({ example: 'NG', nullable: true })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @Transform(upper)
  @Matches(NATIONALITY_PATTERN)
  nationality?: string | null;

  @IsOptional()
  @IsBoolean()
  showReligion?: boolean;

  @IsOptional()
  @IsBoolean()
  showNationality?: boolean;

  /** Not editable; present only so the API can return a clear IMMUTABLE_FIELD error. */
  @ApiProperty({ required: false, deprecated: true })
  @IsOptional()
  dateOfBirth?: unknown;
}

export class InterestDto {
  id!: number;
  slug!: string;
  name!: string;
  category!: string;
  emoji!: string | null;
}

export class ProfileResponse {
  userId!: string;
  status!: string;
  verified!: boolean;
  firstName!: string | null;
  /** Calendar date, `YYYY-MM-DD`. */
  dateOfBirth!: string;
  /** Completed years, worked out in the user's time zone. */
  age!: number;
  /** IANA zone the server uses for this user's calendar logic. Updated from `X-Time-Zone`. */
  @ApiProperty({ example: 'Africa/Lagos' }) timeZone!: string;
  @ApiProperty({ enum: SEXES, nullable: true }) sex!: Sex | null;
  @ApiProperty({ enum: SEXES, isArray: true }) seeking!: Sex[];
  @ApiProperty({ enum: INTENTS, nullable: true }) intent!: Intent | null;
  bio!: string | null;
  city!: string | null;
  @ApiProperty({ enum: RELIGIONS, nullable: true }) religion!: Religion | null;
  nationality!: string | null;
  showReligion!: boolean;
  showNationality!: boolean;
  interests!: InterestDto[];
  /** 0..100 */
  completeness!: number;
}

export class SetInterestsDto {
  @IsArray()
  @ArrayMinSize(3)
  @ArrayMaxSize(10)
  @ArrayUnique()
  @IsInt({ each: true })
  interestIds!: number[];
}

export class PreferencesDto {
  @IsInt()
  @Min(18)
  @Max(99)
  ageMin!: number;

  @IsInt()
  @Min(18)
  @Max(99)
  ageMax!: number;

  @IsInt()
  @Min(1)
  @Max(500)
  maxDistanceKm!: number;

  @ApiProperty({ enum: SEXES, isArray: true })
  @IsArray()
  @ArrayUnique()
  @IsIn(SEXES, { each: true })
  sexes!: Sex[];

  /** Empty means any. Only matches people who chose to show their nationality. */
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(20)
  @Transform(({ value }: { value: unknown }) =>
    Array.isArray(value)
      ? value.map((v: unknown) => (typeof v === 'string' ? v.trim().toUpperCase() : v))
      : value,
  )
  @Matches(NATIONALITY_PATTERN, { each: true })
  nationalities!: string[];

  /** Empty means any. Only matches people who chose to show their religion. */
  @ApiProperty({ enum: RELIGIONS, isArray: true })
  @IsArray()
  @ArrayUnique()
  @IsIn(RELIGIONS, { each: true })
  religions!: Religion[];
}
