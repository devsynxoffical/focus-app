import { assertConfig, config } from './config.js';
import { createPool, migrate } from './db.js';
import { createApp } from './app.js';

assertConfig();
const pool = createPool(config.databaseUrl);
await migrate(pool);
createApp({ pool }).listen(config.port, () => console.log(`API listening on :${config.port}`));
