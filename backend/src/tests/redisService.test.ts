import assert from 'node:assert/strict';
import test from 'node:test';

process.env.USE_MEMORY_STORE = 'true';

test('freezeRoom locks room for 5 hours by default', async () => {
  const { redisService } = await import('../services/redisService.js');
  const before = Date.now();
  const record = await redisService.freezeRoom(
    'room-test-5h',
    '18+ speech detected',
    'user-123',
    0.92,
  );

  assert.equal(record.roomId, 'room-test-5h');
  assert.equal(record.offendingUserId, 'user-123');
  const frozenUntilMs = new Date(record.frozenUntil).getTime();
  // ~5 hours (18,000 seconds)
  assert.ok(frozenUntilMs - before >= 17_990_000);

  const fetched = await redisService.getRoomFreeze('room-test-5h');
  assert.ok(fetched !== null);
  assert.equal(fetched?.reason, '18+ speech detected');
});
