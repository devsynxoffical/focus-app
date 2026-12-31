import { test } from 'node:test';
import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';
import { config } from '../src/config.js';
import { verifyApple, verifyGoogle } from '../src/auth/social.js';

config.appleBundleIds = ['com.example.focus'];
config.googleClientIds = ['web-client'];

const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
const getKeys = async () => [{ ...publicKey.export({ format: 'jwk' }), kid: 'k1' }];
const sign = (claims, key = privateKey) => jwt.sign(claims, key, { algorithm: 'RS256', keyid: 'k1', expiresIn: 300 });
const base = { iss: 'https://appleid.apple.com', aud: 'com.example.focus', sub: 's1', email: 'X@ex.com', email_verified: 'true' };

test('apple: accepts a valid token', async () => {
  assert.deepEqual(await verifyApple(sign(base), { getKeys }), { sub: 's1', email: 'x@ex.com', clientId: 'com.example.focus' });
});

test('apple: rejects other app, forged signature, wrong issuer, garbage', async () => {
  const other = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey;
  for (const t of [sign({ ...base, aud: 'com.other' }), sign(base, other), sign({ ...base, iss: 'https://x' }), 'garbage']) {
    await assert.rejects(verifyApple(t, { getKeys }), { status: 401 });
  }
});

test('google: checks issuer, audience and verified email', async () => {
  const info = { iss: 'https://accounts.google.com', aud: 'web-client', sub: 'g', email: 'G@ex.com', email_verified: 'true' };
  assert.equal((await verifyGoogle('t', { fetchInfo: async () => info })).email, 'g@ex.com');
  for (const bad of [{ ...info, aud: 'other' }, { ...info, email_verified: 'false' }, { ...info, iss: 'evil' }]) {
    await assert.rejects(verifyGoogle('t', { fetchInfo: async () => bad }), { status: 401 });
  }
  const rejected = async () => { const e = new Error('x'); e.upstreamStatus = 400; throw e; };
  await assert.rejects(verifyGoogle('t', { fetchInfo: rejected }), { status: 401 });
});
