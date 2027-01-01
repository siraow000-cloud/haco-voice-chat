import dotenv from 'dotenv';

dotenv.config();

export const env = {
  port: Number(process.env.PORT || 3000),
  redisUrl: process.env.REDIS_URL || 'redis://localhost:6379',
  aiModerationUrl: process.env.AI_MODERATION_URL || 'http://localhost:8000',
  freezeDurationSeconds: Number(process.env.FREEZE_DURATION_SECONDS || 5 * 60 * 60), // 5 hours = 18000s
  internalApiKey: process.env.INTERNAL_API_KEY || 'haco-internal-secret',
};
