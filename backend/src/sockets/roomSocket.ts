import { Server, Socket } from 'socket.io';
import { env } from '../config/env.js';
import { redisService } from '../services/redisService.js';

export function registerRoomSocket(io: Server): void {
  io.on('connection', (socket: Socket) => {
    socket.on('room:join', async (payload: { roomId?: string; userId?: string }) => {
      const roomId = payload?.roomId;
      if (!roomId) return;

      await socket.join(roomId);

      // Immediately enforce existing 5-hour freeze if room is currently locked
      const existingFreeze = await redisService.getRoomFreeze(roomId);
      if (existingFreeze) {
        socket.emit('room:frozen', existingFreeze);
      }
    });

    socket.on(
      'moderation:transcript',
      async (payload: { roomId?: string; userId?: string; transcript?: string }) => {
        const { roomId, userId, transcript } = payload || {};
        if (!roomId || !transcript) return;

        const existingFreeze = await redisService.getRoomFreeze(roomId);
        if (existingFreeze) {
          socket.emit('room:frozen', existingFreeze);
          return;
        }

        try {
          const response = await fetch(`${env.aiModerationUrl}/analyze-text`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ room_id: roomId, user_id: userId || 'unknown', text: transcript }),
          });
          if (!response.ok) return;
          const result = (await response.json()) as {
            is_violation?: boolean;
            confidence?: number;
            reason?: string;
          };

          if (result.is_violation) {
            const freeze = await redisService.freezeRoom(
              roomId,
              result.reason || 'ตรวจพบคำพูดลามกอนาจาร 18+',
              userId,
              result.confidence,
            );
            io.to(roomId).emit('room:frozen', freeze);
          }
        } catch {
          // Non-fatal if AI service is temporarily unreachable
        }
      },
    );
  });
}
