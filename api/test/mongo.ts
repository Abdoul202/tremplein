import mongoose from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';

let memoryServer: MongoMemoryServer | undefined;

export async function connectTestMongo(): Promise<void> {
  if (mongoose.connection.readyState !== 0) {
    return;
  }

  if (!process.env.MONGODB_TEST_URI) {
    try {
      memoryServer = await MongoMemoryServer.create();
    } catch (error) {
      throw new Error('mongodb-memory-server failed. Set MONGODB_TEST_URI to a running MongoDB instance.', {
        cause: error,
      });
    }
  }

  const uri = memoryServer?.getUri() ?? process.env.MONGODB_TEST_URI;

  if (!uri) {
    throw new Error('No MongoDB test URI available.');
  }

  await mongoose.connect(uri, { dbName: 'interntrack-test' });
}

export async function clearTestMongo(): Promise<void> {
  const database = mongoose.connection.db;

  if (!database) {
    return;
  }

  const collections = await database.collections();
  await Promise.all(collections.map((collection) => collection.deleteMany({})));
}

export async function disconnectTestMongo(): Promise<void> {
  await mongoose.disconnect();
  await memoryServer?.stop();
  memoryServer = undefined;
}
