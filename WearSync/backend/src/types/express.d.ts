import 'express-serve-static-core';

declare global {
  namespace Express {
    interface AuthenticatedUser {
      id: string;
      email: string;
      role: 'USER' | 'ADMIN';
    }

    interface Request {
      user?: AuthenticatedUser;
    }
  }
}

export {};
