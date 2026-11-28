import mongoose from 'mongoose';
import type { Request, Response } from 'express';
import { createApp } from '../src/app';
import { env } from '../src/config/env';

// Vercel serverless entry: the Express app is exported as a request handler
// (no app.listen) with a cached Mongoose connection reused across warm invocations.
const app = createApp();
let connectPromise: Promise<unknown> | null = null;

async function ensureConnection(): Promise<void> {
  if (mongoose.connection.readyState === 1) {
    return;
  }
  connectPromise ??= mongoose.connect(env.mongodbUri);
  await connectPromise;
}

export default async function handler(req: Request, res: Response): Promise<void> {
  await ensureConnection();
  await new Promise<void>((resolve, reject) => {
    app(req, res).then(resolve).catch(reject);
  });
}
