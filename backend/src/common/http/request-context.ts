import type { Request } from 'express';

/** Client IP (honours `trust proxy`) and user agent for session and rate-limit bookkeeping. */
export function requestMeta(req: Request): { ip: string | null; userAgent: string | null } {
  return { ip: req.ip ?? null, userAgent: req.get('user-agent') ?? null };
}
