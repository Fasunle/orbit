import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/sequelize';
import { Op, QueryTypes } from 'sequelize';

import { AppError } from '../../common/errors/app-error';
import { CryptoService } from '../../common/crypto/crypto.service';
import { AppConfig } from '../../config/app-config';
import { OtpCode } from '../../database/models';
import { SmsProvider } from '../../integrations/sms/sms.provider';
import { RateLimiter } from '../../redis/rate-limiter';

const OTP_DIGITS = 6;

/**
 * One-time codes over SMS. Only an HMAC of (phone, code) is stored. Attempts are counted
 * with a conditional UPDATE so parallel guesses can't exceed the limit.
 */
@Injectable()
export class OtpService {
  constructor(
    @InjectModel(OtpCode) private readonly codes: typeof OtpCode,
    private readonly sms: SmsProvider,
    private readonly crypto: CryptoService,
    private readonly limiter: RateLimiter,
    private readonly config: AppConfig,
  ) {}

  async request(phone: string, ip: string | null): Promise<{ expiresInSeconds: number }> {
    const windowSeconds = this.config.get('OTP_WINDOW_SECONDS');
    await this.limiter.consume(
      { name: 'otp:phone', limit: this.config.get('OTP_MAX_PER_PHONE_WINDOW'), windowSeconds },
      phone,
    );
    if (ip) {
      await this.limiter.consume(
        { name: 'otp:ip', limit: this.config.get('OTP_MAX_PER_IP_WINDOW'), windowSeconds },
        ip,
      );
    }

    const code = this.config.get('OTP_FAKE_CODE') ?? this.crypto.numericCode(OTP_DIGITS);
    const ttl = this.config.get('OTP_TTL_SECONDS');

    // A new code supersedes any earlier one for the same phone.
    await this.codes.update(
      { consumedAt: new Date() },
      { where: { phone, consumedAt: null, expiresAt: { [Op.gt]: new Date() } } },
    );
    await this.codes.create({
      phone,
      codeHash: this.hash(phone, code),
      expiresAt: new Date(Date.now() + ttl * 1000),
      ip,
    });
    await this.sms.send(phone, `Your ORBIT code is ${code}. It expires in ${Math.round(ttl / 60)} minutes.`);
    return { expiresInSeconds: ttl };
  }

  /** Throws unless `code` is the live code for `phone`; consumes it on success. */
  async verify(phone: string, code: string): Promise<void> {
    const otp = await this.codes.findOne({
      where: { phone, consumedAt: null },
      order: [['createdAt', 'DESC']],
    });
    if (!otp || otp.expiresAt.getTime() <= Date.now())
      throw new AppError('OTP_EXPIRED', 'Code expired, request a new one');

    const max = this.config.get('OTP_MAX_ATTEMPTS');
    const counted = await this.codes.sequelize!.query<{ attempts: number }>(
      `UPDATE otp_codes SET attempts = attempts + 1
       WHERE id = :id AND attempts < :max AND consumed_at IS NULL
       RETURNING attempts`,
      { replacements: { id: otp.id, max }, type: QueryTypes.SELECT },
    );
    const attempts = counted[0]?.attempts;
    if (attempts === undefined) {
      throw new AppError('OTP_TOO_MANY_ATTEMPTS', 'Too many wrong codes, request a new one');
    }

    if (!this.crypto.safeEqualHex(otp.codeHash, this.hash(phone, code))) {
      throw new AppError('OTP_INVALID', 'Wrong code', { attemptsLeft: Math.max(0, max - attempts) });
    }

    const [consumed] = await this.codes.update(
      { consumedAt: new Date() },
      { where: { id: otp.id, consumedAt: null } },
    );
    if (consumed === 0) throw new AppError('OTP_EXPIRED', 'Code already used, request a new one');
  }

  private hash(phone: string, code: string): string {
    return this.crypto.hmac('otp', `${phone}:${code}`);
  }
}
