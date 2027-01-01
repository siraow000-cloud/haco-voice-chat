import Redis from 'ioredis';
import { env } from '../config/env.js';

export interface FreezeRecord {
  roomId: string;
  frozenUntil: string;
  reason: string;
  offendingUserId?: string;
  confidence?: number;
}

class RedisService {
  private client: Redis | null = null;
  private memoryFallback = new Map<string, { value: string; expiresAt: number }>();

  constructor() {
    if (process.env.USE_MEMORY_STORE !== 'true') {
      this.client = new Redis(env.redisUrl, {
        lazyConnect: true,
        maxRetriesPerRequest: 2,
      });
      this.client.on('error', () => {
        // Fallback silently to memory store if Redis is not running locally
      });
    }
  }

  private freezeKey(roomId: string): string {
    return `haco:room:freeze:${roomId}`;
  }

  async freezeRoom(
    roomId: string,
    reason: string,
    offendingUserId?: string,
    confidence?: number,
    durationSeconds: number = env.freezeDurationSeconds,
  ): Promise<FreezeRecord> {
    const frozenUntil = new Date(Date.now() + durationSeconds * 1000).toISOString();
    const record: FreezeRecord = {
      roomId,
      frozenUntil,
      reason,
      offendingUserId,
      confidence,
    };

    const payload = JSON.stringify(record);
    const key = this.freezeKey(roomId);

    try {
      if (this.client && this.client.status === 'ready') {
        await this.client.set(key, payload, 'EX', durationSeconds);
        return record;
      }
    } catch {
      // Fallback to in-memory TTL store
    }

    this.memoryFallback.set(key, {
      value: payload,
      expiresAt: Date.now() + durationSeconds * 1000,
    });
    return record;
  }

  async getRoomFreeze(roomId: string): Promise<FreezeRecord | null> {
    const key = this.freezeKey(roomId);

    try {
      if (this.client && this.client.status === 'ready') {
        const raw = await this.client.get(key);
        return raw ? (JSON.parse(raw) as FreezeRecord) : null;
      }
    } catch {
      // Fallback to in-memory TTL store
    }

    const entry = this.memoryFallback.get(key);
    if (!entry) return null;
    if (Date.now() >= entry.expiresAt) {
      this.memoryFallback.delete(key);
      return null;
    }
    return JSON.parse(entry.value) as FreezeRecord;
  }
}

export const redisService = new RedisService();
