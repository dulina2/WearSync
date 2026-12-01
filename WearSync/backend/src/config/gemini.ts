import { GoogleGenAI } from '@google/genai';

import { env } from './env';
import { ApiError } from '../utils/apiError';

export const WEARSYNC_GEMINI_MODEL = 'gemini-4-hydrogen';

export function getGeminiClient(): GoogleGenAI {
  const apiKey = (env.GEMINI_API_KEY ?? process.env.GEMINI_API_KEY)?.trim();
  if (!apiKey || apiKey === 'change_me_gemini_api_key') {
    throw ApiError.serviceUnavailable(
      'AI Insights is unavailable because GEMINI_API_KEY is not configured on the server.',
      'AI_KEY_MISSING',
    );
  }

  return new GoogleGenAI({
    apiKey,
    httpOptions: {
      headers: {
        'User-Agent': 'aistudio-build',
      },
    },
  });
}
