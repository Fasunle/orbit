import { type CallHandler, type ExecutionContext, Injectable, Logger, type NestInterceptor } from '@nestjs/common';
import { InjectModel } from '@nestjs/sequelize';
import type { Observable } from 'rxjs';
import { Op } from 'sequelize';

import type { AuthedRequest } from '../../common/auth/auth.decorators';
import { headerTimeZone } from '../../common/time/time-zone.http';
import { User } from '../../database/models';

const MAX_TRACKED_USERS = 50_000;

/**
 * Keeps `users.time_zone` equal to the zone the signed-in user's device reports in
 * `X-Time-Zone`, before the handler runs, so the handler and later background jobs agree
 * on the user's "today".
 *
 * Writes only when the zone changes: this instance remembers what it last saw, and the
 * UPDATE matches no row when the stored value is already equal.
 */
@Injectable()
export class TimeZoneSyncInterceptor implements NestInterceptor {
  private readonly logger = new Logger(TimeZoneSyncInterceptor.name);
  private readonly known = new Map<string, string>();

  constructor(@InjectModel(User) private readonly users: typeof User) {}

  async intercept(context: ExecutionContext, next: CallHandler): Promise<Observable<unknown>> {
    if (context.getType() === 'http') {
      const req = context.switchToHttp().getRequest<AuthedRequest>();
      const zone = req.user ? headerTimeZone(req) : null;
      if (req.user && zone && this.known.get(req.user.id) !== zone) await this.sync(req.user.id, zone);
    }
    return next.handle();
  }

  private async sync(userId: string, timeZone: string): Promise<void> {
    try {
      await this.users.update({ timeZone }, { where: { id: userId, timeZone: { [Op.ne]: timeZone } } });
      if (this.known.size >= MAX_TRACKED_USERS) this.known.clear();
      this.known.set(userId, timeZone);
    } catch (err) {
      // Never fail a request over this; the next request retries.
      this.logger.warn(`time zone sync failed for ${userId}: ${String(err)}`);
    }
  }
}
