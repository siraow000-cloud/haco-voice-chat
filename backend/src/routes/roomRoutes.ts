import { Router } from 'express';
import { Server } from 'socket.io';
import { env } from '../config/env.js';
import { redisService } from '../services/redisService.js';

export function createRoomRouter(io: Server): Router {
  const router = Router();

  router.get('/health', (_req, res) => {
    res.json({ status: 'ok', service: 'haco-voice-backend' });
  });

  router.get('/rooms/:roomId/status', async (req, res) => {
    const { roomId } = req.params;
    const freeze = await redisService.getRoomFreeze(roomId);
    if (freeze) {
      res.json({ roomId, status: 'FROZEN', freeze });
      return;
    }
    res.json({ roomId, status: 'ACTIVE', freeze: null });
  });

  /**
   * Webhook called by the Python AI Speech Moderation service when 18+ speech is detected.
   * Freezes the room for 5 hours (18,000 seconds) and notifies all connected clients.
   */
  router.post('/moderation/freeze', async (req, res) => {
    const apiKey = req.header('x-internal-api-key');
    if (apiKey !== env.internalApiKey) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const { roomId, reason, offendingUserId, confidence } = req.body as {
      roomId?: string;
      reason?: string;
      offendingUserId?: string;
      confidence?: number;
    };

    if (!roomId) {
      res.status(400).json({ error: 'roomId is required' });
      return;
    }

    const freezeRecord = await redisService.freezeRoom(
      roomId,
      reason || 'ตรวจพบคำพูดลามกอนาจาร 18+',
      offendingUserId,
      confidence,
    );

    io.to(roomId).emit('room:frozen', freezeRecord);
    res.json({ status: 'FROZEN', freeze: freezeRecord });
  });

  return router;
}
