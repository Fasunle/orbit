import { Injectable, Logger } from '@nestjs/common';

import { AppError } from '../../common/errors/app-error';
import { AppConfig } from '../../config/app-config';

/** Sends transactional SMS. Inject `SmsProvider`; the implementation is chosen by `SMS_PROVIDER`. */
export abstract class SmsProvider {
  abstract send(toE164: string, text: string): Promise<void>;
}

/** Local dev and tests: never sends, keeps the last message per number for assertions. */
@Injectable()
export class FakeSmsProvider extends SmsProvider {
  private readonly logger = new Logger('FakeSms');
  readonly outbox = new Map<string, string>();

  send(toE164: string, text: string): Promise<void> {
    this.outbox.set(toE164, text);
    this.logger.log(`SMS to ***${toE164.slice(-4)}: ${text}`);
    return Promise.resolve();
  }
}

@Injectable()
export class TermiiSmsProvider extends SmsProvider {
  private readonly logger = new Logger('TermiiSms');

  constructor(private readonly config: AppConfig) {
    super();
  }

  async send(toE164: string, text: string): Promise<void> {
    const res = await fetch(`${this.config.get('TERMII_BASE_URL')}/api/sms/send`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        api_key: this.config.get('TERMII_API_KEY'),
        to: toE164.replace(/^\+/, ''),
        from: this.config.get('TERMII_SENDER_ID') ?? 'ORBIT',
        sms: text,
        type: 'plain',
        channel: 'dnd',
      }),
      signal: AbortSignal.timeout(10_000),
    });
    if (!res.ok) {
      this.logger.error(`Termii send failed with HTTP ${res.status}`);
      throw new AppError('PROVIDER_ERROR', 'Could not send SMS, please try again');
    }
  }
}
