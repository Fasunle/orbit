import { Injectable, Logger } from '@nestjs/common';

export interface PushMessage {
  title: string;
  body: string;
  data?: Record<string, string>;
}

export interface PushResult {
  /** Tokens the provider reported as invalid; callers delete them. */
  invalidTokens: string[];
}

/** Firebase Cloud Messaging. Chosen by `PUSH_PROVIDER`. */
export abstract class PushProvider {
  abstract send(tokens: string[], message: PushMessage): Promise<PushResult>;
}

@Injectable()
export class FakePushProvider extends PushProvider {
  private readonly logger = new Logger('FakePush');
  readonly sent: Array<{ tokens: string[]; message: PushMessage }> = [];

  send(tokens: string[], message: PushMessage): Promise<PushResult> {
    this.sent.push({ tokens, message });
    this.logger.log(`push x${tokens.length}: ${message.title}`);
    return Promise.resolve({ invalidTokens: tokens.filter((t) => t.startsWith('invalid')) });
  }
}
