import type { NextFunction, Request, Response } from 'express';

import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';
import { verifyAccessToken } from '../utils/jwt';

/**
 * Verifies the Bearer JWT access token and resolves the active non-deleted user
 * from the database. Never trusts userId supplied by the client.
 */
export async function requireAuth(
  req: Request,
  _res: Response,
  next: NextFunction,
): Promise<void> {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      next(ApiError.unauthorized('Missing or invalid Authorization header'));
      return;
    }

    const token = authHeader.slice('Bearer '.length).trim();
    if (!token) {
      next(ApiError.unauthorized('Access token is empty'));
      return;
    }

    let payload;
    try {
      payload = verifyAccessToken(token);
    } catch {
      next(ApiError.unauthorized('Invalid or expired access token'));
      return;
    }

    const user = await prisma.user.findFirst({
      where: {
        id: payload.sub,
        deletedAt: null,
      },
      select: {
        id: true,
        email: true,
        role: true,
      },
    });

    if (!user) {
      next(ApiError.unauthorized('User account is no longer active'));
      return;
    }

    req.user = {
      id: user.id,
      email: user.email,
      role: user.role,
    };
    next();
  } catch (error) {
    next(error);
  }
}
