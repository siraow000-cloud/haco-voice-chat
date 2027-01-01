import cors from 'cors';
import express from 'express';
import http from 'http';
import { Server } from 'socket.io';
import { env } from './config/env.js';
import { createRoomRouter } from './routes/roomRoutes.js';
import { registerRoomSocket } from './sockets/roomSocket.js';

const app = express();
app.use(cors());
app.use(express.json());

const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*' },
});

app.use('/api', createRoomRouter(io));
registerRoomSocket(io);

server.listen(env.port, () => {
  console.log(`Haco Voice Backend listening on port ${env.port}`);
});
