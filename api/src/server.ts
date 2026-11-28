import mongoose from 'mongoose';
import { createApp } from './app';
import { env } from './config/env';

async function main(): Promise<void> {
  await mongoose.connect(env.mongodbUri);
  const app = createApp();
  app.listen(env.port, () => {
    console.log(`InternTrack API listening on port ${env.port}`);
  });
}

main().catch((error: unknown) => {
  console.error('Failed to start API:', error);
  process.exitCode = 1;
});
