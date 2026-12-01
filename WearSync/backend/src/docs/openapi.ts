export const openApiSpec = {
  openapi: '3.0.3',
  info: {
    title: 'WearSync Companion API',
    version: '1.0.0',
    description:
      'REST API for WearSync smart wearable companion app covering Auth, User Preferences & Privacy Consents, Activity Summaries & Tracking, Devices, Wearable Batch Sync, Heart Rate & Sleep Metrics, Goals, Notifications, and AI Insights.',
  },
  servers: [
    {
      url: '/api',
      description: 'WearSync API Base Path',
    },
  ],
  components: {
    securitySchemes: {
      bearerAuth: {
        type: 'http',
        scheme: 'bearer',
        bearerFormat: 'JWT',
      },
    },
    schemas: {
      ErrorEnvelope: {
        type: 'object',
        properties: {
          success: { type: 'boolean', example: false },
          error: {
            type: 'object',
            properties: {
              code: { type: 'string', example: 'VALIDATION_ERROR' },
              message: { type: 'string', example: 'Validation failed' },
            },
          },
        },
      },
    },
  },
  paths: {
    '/health': {
      get: {
        summary: 'API Health Check',
        tags: ['System'],
        responses: {
          '200': { description: 'Service is running' },
        },
      },
    },
    '/auth/register': {
      post: {
        summary: 'Register a new user account',
        tags: ['Auth'],
        responses: {
          '201': { description: 'Account created and JWT tokens issued' },
          '409': { description: 'Email already registered' },
        },
      },
    },
    '/auth/login': {
      post: {
        summary: 'Sign in with email and password',
        tags: ['Auth'],
        responses: {
          '200': { description: 'Authenticated and JWT tokens issued' },
          '401': { description: 'Invalid credentials' },
        },
      },
    },
    '/auth/refresh': {
      post: {
        summary: 'Rotate refresh token for new access/refresh pair',
        tags: ['Auth'],
        responses: {
          '200': { description: 'Fresh token pair issued' },
          '401': { description: 'Invalid or revoked refresh token' },
        },
      },
    },
    '/auth/logout': {
      post: {
        summary: 'Revoke refresh session token',
        tags: ['Auth'],
        responses: {
          '200': { description: 'Signed out successfully' },
        },
      },
    },
    '/auth/forgot-password': {
      post: {
        summary: 'Request password reset instructions',
        tags: ['Auth'],
        responses: {
          '200': { description: 'Generic confirmation returned' },
        },
      },
    },
    '/auth/reset-password': {
      post: {
        summary: 'Reset password using issued reset token',
        tags: ['Auth'],
        responses: {
          '200': { description: 'Password updated' },
          '400': { description: 'Invalid or expired reset token' },
        },
      },
    },
    '/users/me': {
      get: {
        summary: 'Get authenticated user profile',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Current user profile' },
          '401': { description: 'Unauthorized' },
        },
      },
      put: {
        summary: 'Update authenticated user profile',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Profile updated' },
        },
      },
      delete: {
        summary: 'Soft-delete account and revoke refresh tokens',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Account deleted' },
        },
      },
    },
    '/activity/daily': {
      get: {
        summary: 'Get daily activity summary for a YYYY-MM-DD date in the user timezone',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Daily activity summary with data provenance' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/activity/weekly': {
      get: {
        summary: 'Get 7-day rolling activity summary with daily chart points',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Weekly activity summary with data provenance' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/activity/monthly': {
      get: {
        summary: 'Get 30-day rolling activity summary with aggregated totals',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Monthly activity summary with data provenance' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/activity/history': {
      get: {
        summary: 'List paginated activity and workout history with date and dataSource filters',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Paginated activity and workout records' },
        },
      },
    },
    '/activity/manual': {
      post: {
        summary: 'Log a manual activity entry (server enforces MANUAL provenance and recomputes daily summary)',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Manual activity record created' },
        },
      },
    },
    '/activity/workouts': {
      get: {
        summary: 'List paginated workout records',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Paginated workout records' },
        },
      },
      post: {
        summary: 'Log a manual workout entry',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Workout created' },
        },
      },
    },
    '/activity/{id}': {
      get: {
        summary: 'Get a single activity record owned by the user',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Activity record detail' },
          '404': { description: 'Record not found' },
        },
      },
      delete: {
        summary: 'Soft-delete an activity record and recompute daily rollup',
        tags: ['Activity'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Activity record deleted' },
        },
      },
    },
    '/devices': {
      get: {
        summary: 'List wearable devices registered to the authenticated user',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Registered wearables list' },
          '401': { description: 'Unauthorized' },
        },
      },
      post: {
        summary: 'Register a compatible wearable device and record PAIRED event',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Device registered' },
          '409': { description: 'Device already registered' },
        },
      },
    },
    '/devices/{id}': {
      get: {
        summary: 'Get wearable details, connection events, and sync logs',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Device detail with connection history and sync logs' },
          '404': { description: 'Device not found' },
        },
      },
      put: {
        summary: 'Update wearable metadata, status, or battery telemetry',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Device updated' },
          '404': { description: 'Device not found' },
        },
      },
      delete: {
        summary: 'Soft-remove wearable device from user account',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Device removed' },
          '404': { description: 'Device not found' },
        },
      },
    },
    '/devices/{id}/disconnect': {
      post: {
        summary: 'Mark wearable as DISCONNECTED and append connection audit event',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Device disconnected' },
        },
      },
    },
    '/devices/{id}/sync': {
      post: {
        summary: 'Record device sync batch result and update lastSyncedAt',
        tags: ['Devices'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Sync recorded and device updated' },
          '400': { description: 'Unsupported device protocol cannot sync' },
        },
      },
    },
    '/sync/batch': {
      post: {
        summary: 'Ingest normalized wearable activity, heart-rate, sleep, and workout batch with externalRecordId deduplication',
        tags: ['Wearable Sync'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Batch ingested with deduplication metrics and updated daily rollups' },
          '400': { description: 'Validation error or unsupported device protocol' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/sync/logs': {
      get: {
        summary: 'List recent device synchronization audit logs for authenticated user',
        tags: ['Wearable Sync'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Synchronization log entries' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/metrics/heart-rate': {
      get: {
        summary: 'Get aggregated heart-rate trend stats, samples, and non-medical disclaimer',
        tags: ['Health Metrics'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Heart-rate summary with provenance and disclaimer' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/metrics/heart-rate/manual': {
      post: {
        summary: 'Log a manual BPM measurement (server enforces MANUAL provenance)',
        tags: ['Health Metrics'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Manual heart-rate record created' },
          '400': { description: 'Validation error' },
        },
      },
    },
    '/metrics/sleep': {
      get: {
        summary: 'Get sleep duration averages, stage breakdowns, and non-medical disclaimer',
        tags: ['Health Metrics'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Sleep trend summary with provenance and disclaimer' },
          '401': { description: 'Unauthorized' },
        },
      },
    },
    '/metrics/sleep/manual': {
      post: {
        summary: 'Log a manual sleep interval with optional sleep stage minutes',
        tags: ['Health Metrics'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Manual sleep record created' },
          '400': { description: 'Validation error' },
        },
      },
    },
    '/goals': {
      get: {
        summary: 'List user activity goals with live real-data progress',
        tags: ['Goals'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Goals list with progress ratios' },
        },
      },
      post: {
        summary: 'Create a daily or weekly activity/sleep goal',
        tags: ['Goals'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Goal created' },
        },
      },
    },
    '/goals/{id}': {
      put: {
        summary: 'Update an owned activity goal',
        tags: ['Goals'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Goal updated' },
          '404': { description: 'Goal not found' },
        },
      },
      delete: {
        summary: 'Soft-delete an owned activity goal',
        tags: ['Goals'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Goal removed' },
        },
      },
    },
    '/notifications': {
      get: {
        summary: 'List in-app notifications, unread count, and reminder preferences',
        tags: ['Notifications'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Notifications feed and settings' },
        },
      },
    },
    '/notifications/read-all': {
      post: {
        summary: 'Mark all unread notifications as read',
        tags: ['Notifications'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'All notifications marked read' },
        },
      },
    },
    '/notifications/{id}/read': {
      post: {
        summary: 'Mark a single owned notification as read',
        tags: ['Notifications'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Notification marked read' },
        },
      },
    },
    '/notifications/settings': {
      get: {
        summary: 'Get user reminder and alert notification preferences',
        tags: ['Notifications'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Notification preferences' },
        },
      },
      put: {
        summary: 'Update reminder schedule and alert preferences',
        tags: ['Notifications'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Preferences updated' },
          '400': { description: 'Invalid HH:MM time or payload' },
        },
      },
    },
    '/insights': {
      get: {
        summary: 'Fetch saved AI summaries, recent real-metric snapshot, and conversation list',
        tags: ['AI Insights'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Saved AI insights and conversations' },
        },
      },
    },
    '/insights/summary': {
      post: {
        summary: 'Generate a server-side Gemini weekly/daily informational summary from user-scoped records',
        tags: ['AI Insights'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Generated and stored AI insight summary' },
          '403': { description: 'AI consent revoked' },
          '503': { description: 'Gemini service unavailable or key unconfigured' },
        },
      },
    },
    '/insights/chat': {
      post: {
        summary: 'Send a privacy-scoped informational question to WearSync Gemini proxy',
        tags: ['AI Insights'],
        security: [{ bearerAuth: [] }],
        responses: {
          '201': { description: 'Assistant reply stored and returned' },
          '403': { description: 'AI consent revoked' },
          '503': { description: 'Gemini service unavailable' },
        },
      },
    },
    '/insights/conversations/{id}': {
      get: {
        summary: 'Get messages for an owned AI conversation',
        tags: ['AI Insights'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Conversation thread' },
          '404': { description: 'Conversation not found' },
        },
      },
      delete: {
        summary: 'Soft-delete an owned AI conversation',
        tags: ['AI Insights'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Conversation deleted' },
        },
      },
    },
    '/users/settings': {
      get: {
        summary: 'Get user theme, locale, distance unit, and auto-sync preferences',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'User preferences' },
        },
      },
      put: {
        summary: 'Update user theme, locale, distance unit, or auto-sync preferences',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Updated preferences' },
        },
      },
    },
    '/users/consents': {
      get: {
        summary: 'List granular privacy consent statuses for the authenticated user',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Privacy consent statuses' },
        },
      },
      put: {
        summary: 'Grant or revoke a specific privacy consent and log audit record',
        tags: ['Users'],
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Updated privacy consent entry' },
        },
      },
    },
  },
};
