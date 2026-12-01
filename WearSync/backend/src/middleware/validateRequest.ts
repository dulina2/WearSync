import type { NextFunction, Request, Response } from 'express';
import type { ZodTypeAny } from 'zod';

import { ApiError } from '../utils/apiError';

interface ValidationSchemas {
  body?: ZodTypeAny;
  query?: ZodTypeAny;
  params?: ZodTypeAny;
}

export function validateRequest(schemas: ValidationSchemas) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    try {
      if (schemas.body) {
        req.body = schemas.body.parse(req.body);
      }
      if (schemas.query) {
        req.query = schemas.query.parse(req.query);
      }
      if (schemas.params) {
        req.params = schemas.params.parse(req.params);
      }
      next();
    } catch (error: unknown) {
      if (error && typeof error === 'object' && 'issues' in error) {
        next(ApiError.badRequest('Validation failed', (error as { issues: unknown }).issues));
        return;
      }
      next(ApiError.badRequest('Invalid request payload'));
    }
  };
}
