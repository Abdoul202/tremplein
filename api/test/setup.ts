import { existsSync } from 'node:fs';
import path from 'node:path';

process.env.MONGOMS_DOWNLOAD_DIR ??= path.join(process.cwd(), '.cache', 'mongodb-binaries');

if (!process.env.MONGOMS_SYSTEM_BINARY && existsSync('/usr/bin/mongod')) {
  process.env.MONGOMS_SYSTEM_BINARY = '/usr/bin/mongod';
}

process.env.MONGODB_URI ??= 'mongodb://127.0.0.1:27017/interntrack-test';
process.env.JWT_ACCESS_SECRET ??= 'test-access-secret-with-at-least-32-characters';
process.env.JWT_REFRESH_SECRET ??= 'test-refresh-secret-with-at-least-32-characters';
process.env.ACCESS_TTL ??= '15m';
process.env.REFRESH_TTL ??= '7d';
