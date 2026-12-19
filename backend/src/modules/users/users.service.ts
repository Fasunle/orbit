import { randomInt } from 'node:crypto';

import { Injectable, Logger } from '@nestjs/common';
import { InjectConnection, InjectModel } from '@nestjs/sequelize';
import { UniqueConstraintError, type Transaction } from 'sequelize';
import type { Sequelize } from 'sequelize-typescript';

import { AppError } from '../../common/errors/app-error';
import { CryptoService } from '../../common/crypto/crypto.service';
import type { LocalDate } from '../../common/time/time-zone';
import { TimeService } from '../../common/time/time.service';
import { Preference, Profile, ProfileSensitive, Referral, User, Wallet } from '../../database/models';
import { MIN_AGE } from './age';

const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const RESTORE_WINDOW_MS = 30 * 86_400_000;

export interface NewAccount {
  phone?: string;
  google?: { sub: string; email: string | null };
  apple?: { sub: string; email: string | null };
  dateOfBirth: LocalDate;
  /** The device's IANA zone, if it sent one; otherwise the default zone. */
  timeZone?: string | null;
  termsVersion: string;
  privacyVersion: string;
  referralCode?: string;
  deviceId: string;
}

@Injectable()
export class UsersService {
  private readonly logger = new Logger(UsersService.name);

  constructor(
    @InjectConnection() private readonly sequelize: Sequelize,
    @InjectModel(User) private readonly users: typeof User,
    @InjectModel(Referral) private readonly referrals: typeof Referral,
    private readonly crypto: CryptoService,
    private readonly time: TimeService,
  ) {}

  findById(id: string, transaction?: Transaction): Promise<User | null> {
    return this.users.findByPk(id, { transaction });
  }

  async getOrThrow(id: string): Promise<User> {
    const user = await this.findById(id);
    if (!user || user.status === 'deleted') throw new AppError('NOT_FOUND', 'User not found');
    return user;
  }

  findByPhone(phone: string): Promise<User | null> {
    return this.users.findOne({ where: { phone } });
  }

  findBySocial(provider: 'google' | 'apple', sub: string): Promise<User | null> {
    return this.users.findOne({ where: provider === 'google' ? { googleSub: sub } : { appleSub: sub } });
  }

  /**
   * Creates the user with its 1:1 rows (profile, preferences, sensitive, wallet) in one
   * transaction. Under-18s are refused before anything is written.
   */
  async createAccount(input: NewAccount): Promise<User> {
    // Age where the user is: an 18th birthday counts from local midnight, not UTC midnight.
    const timeZone = this.time.zone(input.timeZone);
    if (this.time.ageOf(input.dateOfBirth, timeZone) < MIN_AGE)
      throw new AppError('UNDERAGE', 'You must be 18 or older to use ORBIT');

    for (let attempt = 0; attempt < 5; attempt++) {
      try {
        return await this.sequelize.transaction(async (transaction) => {
          const now = new Date();
          const user = await this.users.create(
            {
              phone: input.phone ?? null,
              phoneVerifiedAt: input.phone ? now : null,
              googleSub: input.google?.sub ?? null,
              appleSub: input.apple?.sub ?? null,
              email: input.google?.email ?? input.apple?.email ?? null,
              dateOfBirth: input.dateOfBirth,
              timeZone,
              termsVersion: input.termsVersion,
              termsAcceptedAt: now,
              privacyVersion: input.privacyVersion,
              privacyAcceptedAt: now,
              referralCode: this.newReferralCode(),
            },
            { transaction },
          );
          const userId = user.id;
          await Promise.all([
            Profile.create({ userId }, { transaction }),
            Preference.create({ userId }, { transaction }),
            ProfileSensitive.create({ userId }, { transaction }),
            Wallet.create({ userId }, { transaction }),
          ]);
          if (input.referralCode)
            await this.attachReferral(user, input.referralCode, input.deviceId, transaction);
          return user;
        });
      } catch (err) {
        // Only a referral-code collision is worth retrying; anything else (e.g. phone taken) is real.
        if (err instanceof UniqueConstraintError && err.fields && 'referral_code' in err.fields) continue;
        if (err instanceof UniqueConstraintError) throw new AppError('CONFLICT', 'Account already exists');
        throw err;
      }
    }
    throw new AppError('INTERNAL', 'Could not create account');
  }

  /** Blocks banned / suspended users and restores soft-deleted accounts inside the 30-day window. */
  async assertCanSignIn(user: User): Promise<User> {
    switch (user.status) {
      case 'banned':
        throw new AppError('ACCOUNT_BANNED', 'This account has been banned');
      case 'suspended':
        throw new AppError('ACCOUNT_SUSPENDED', 'This account is suspended');
      case 'deleted': {
        const deletedAt = user.deletedAt?.getTime() ?? 0;
        if (Date.now() - deletedAt > RESTORE_WINDOW_MS) throw new AppError('NOT_FOUND', 'Account not found');
        return user.update({ status: user.verifiedAt ? 'active' : 'pending', deletedAt: null });
      }
      default:
        return user;
    }
  }

  async attachPhone(userId: string, phone: string): Promise<User> {
    const owner = await this.findByPhone(phone);
    if (owner && owner.id !== userId)
      throw new AppError('PHONE_TAKEN', 'This number is linked to another account');
    const user = await this.getOrThrow(userId);
    return user.update({ phone, phoneVerifiedAt: new Date() });
  }

  private async attachReferral(invitee: User, code: string, deviceId: string, transaction: Transaction) {
    const inviter = await this.users.findOne({
      attributes: ['id'],
      where: { referralCode: code.trim().toUpperCase() },
      transaction,
    });
    if (!inviter) {
      this.logger.debug('Unknown referral code at sign-up; ignoring');
      return;
    }
    await this.referrals.create(
      {
        inviterId: inviter.id,
        inviteeId: invitee.id,
        source: 'code',
        inviteePhoneHash: invitee.phone ? this.crypto.hmac('referral-phone', invitee.phone) : null,
        inviteeDeviceId: deviceId,
      },
      { transaction },
    );
  }

  private newReferralCode(): string {
    let code = '';
    for (let i = 0; i < 8; i++) code += CODE_ALPHABET[randomInt(CODE_ALPHABET.length)];
    return code;
  }
}
