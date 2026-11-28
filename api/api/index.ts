import mongoose from 'mongoose';
import { createApp } from '../src/app';
import { env } from '../src/config/env';

// Vercel serverless entry. The Express app is exported as the request handler
// (no app.listen). Mongoose buffers commands until the connection opens, so a
// cold-start request arriving mid-connect is safe.
void mongoose.connect(env.mongodbUri);

const app = createApp();

export default app;
