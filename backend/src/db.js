import fs from 'node:fs';
import pg from 'pg';

const schema = fs.readFileSync(new URL('./schema.sql', import.meta.url), 'utf8');

export const createPool = (connectionString) => {
  const ssl = /sslmode=require/.test(connectionString) ? { rejectUnauthorized: false } : undefined;
  return new pg.Pool({ connectionString, ssl, max: 10 });
};

export const migrate = (pool) => pool.query(schema);

// Runs fn inside a transaction and returns its result.
export const tx = async (pool, fn) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
};
