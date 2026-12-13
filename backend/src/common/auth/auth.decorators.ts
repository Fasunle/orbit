import { createParamDecorator, type ExecutionContext, SetMetadata } from '@nestjs/common';
import type { Request } from 'express';

export interface AuthUser {
  /** User id. */
  id: string;
  /** Session id the access token belongs to. */
  sessionId: string;
}

export type AuthedRequest = Request & { user?: AuthUser };

export const IS_PUBLIC = 'auth:isPublic';

/** Skips the global JWT guard (sign-in endpoints, webhooks, public pages). */
export const Public = () => SetMetadata(IS_PUBLIC, true);

/** The signed-in user. Only use on routes behind the JWT guard. */
export const CurrentUser = createParamDecorator((_data: unknown, ctx: ExecutionContext): AuthUser => {
  const req = ctx.switchToHttp().getRequest<AuthedRequest>();
  if (!req.user) throw new Error('CurrentUser used on a public route');
  return req.user;
});
