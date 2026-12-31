import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';
import { config } from '../config.js';
import { unauthorized } from '../errors.js';

// Sign-in tokens from Apple and Google are verified here, so the server
// never trusts an email or user ID sent by the client.

const APPLE_KEYS_URL = 'https://appleid.apple.com/auth/keys';
const KEY_TTL_MS = 6 * 60 * 60 * 1000;
let appleKeys = { keys: [], at: 0 };

const getJson = async (url, init) => {
  const res = await fetch(url, init);
  if (!res.ok) {
    const err = new Error(`${new URL(url).host} answered ${res.status}`);
    err.upstreamStatus = res.status;
    throw err;
  }
  return res.json();
};

const fetchAppleKeys = async (force) => {
  if (force || !appleKeys.keys.length || Date.now() - appleKeys.at > KEY_TTL_MS) {
    appleKeys = { keys: (await getJson(APPLE_KEYS_URL)).keys || [], at: Date.now() };
  }
  return appleKeys.keys;
};

const isTrue = (v) => v === true || v === 'true';

/** Returns { sub, email } from a verified Apple identity token. */
export const verifyApple = async (identityToken, { getKeys = fetchAppleKeys } = {}) => {
  const kid = jwt.decode(identityToken, { complete: true })?.header?.kid;
  if (!kid) throw unauthorized('Invalid Apple sign-in', 'invalid_apple_token');
  let jwk = (await getKeys(false)).find((k) => k.kid === kid);
  if (!jwk) jwk = (await getKeys(true)).find((k) => k.kid === kid);
  if (!jwk) throw unauthorized('Invalid Apple sign-in', 'invalid_apple_token');
  if (!config.appleBundleIds.length) throw new Error('APPLE_BUNDLE_IDS is not set');
  try {
    const p = jwt.verify(identityToken, crypto.createPublicKey({ key: jwk, format: 'jwk' }), {
      algorithms: ['RS256'],
      issuer: 'https://appleid.apple.com',
      audience: config.appleBundleIds,
    });
    return { sub: p.sub, email: p.email && isTrue(p.email_verified) ? p.email.toLowerCase() : null, clientId: p.aud };
  } catch {
    throw unauthorized('Invalid Apple sign-in', 'invalid_apple_token');
  }
};

/** Returns { sub, email, name } from a verified Google ID token. */
export const verifyGoogle = async (idToken, { fetchInfo = getJson } = {}) => {
  let info;
  try {
    info = await fetchInfo(`https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`);
  } catch (e) {
    if (e.upstreamStatus && e.upstreamStatus < 500) throw unauthorized('Invalid Google sign-in', 'invalid_google_token');
    throw e;
  }
  const issuerOk = ['accounts.google.com', 'https://accounts.google.com'].includes(info.iss);
  const audienceOk = config.googleClientIds.includes(info.aud);
  if (!issuerOk || !audienceOk || !info.email || !isTrue(info.email_verified)) {
    throw unauthorized('Invalid Google sign-in', 'invalid_google_token');
  }
  return { sub: info.sub, email: info.email.toLowerCase(), name: info.name || '' };
};

// Sign in with Apple token revocation. Apple asks apps that offer account
// deletion to revoke the user's tokens. This needs a Sign in with Apple key
// from the developer account, set as APPLE_TEAM_ID, APPLE_KEY_ID and
// APPLE_PRIVATE_KEY (the .p8 file's contents). Without them it is skipped.

const appleConfigured = () => Boolean(config.appleTeamId && config.appleKeyId && config.applePrivateKey);

const clientSecret = (clientId) =>
  jwt.sign({}, config.applePrivateKey.replace(/\\n/g, '\n'), {
    algorithm: 'ES256',
    keyid: config.appleKeyId,
    issuer: config.appleTeamId,
    subject: clientId,
    audience: 'https://appleid.apple.com',
    expiresIn: '5m',
  });

const appleForm = (url, fields) =>
  fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams(fields),
  });

export const appleTokens = {
  /** Trades a sign-in authorization code for a refresh token, or null. */
  exchangeCode: async (code, clientId) => {
    if (!appleConfigured()) return null;
    const res = await appleForm('https://appleid.apple.com/auth/token', {
      client_id: clientId,
      client_secret: clientSecret(clientId),
      code,
      grant_type: 'authorization_code',
    });
    if (!res.ok) throw new Error(`Apple token exchange answered ${res.status}`);
    return (await res.json()).refresh_token || null;
  },
  /** Revokes a refresh token. Returns false when not configured. */
  revoke: async (token, clientId) => {
    if (!appleConfigured()) return false;
    const res = await appleForm('https://appleid.apple.com/auth/revoke', {
      client_id: clientId,
      client_secret: clientSecret(clientId),
      token,
      token_type_hint: 'refresh_token',
    });
    if (!res.ok) throw new Error(`Apple token revoke answered ${res.status}`);
    return true;
  },
};
