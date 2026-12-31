const list = (v) => (v || '').split(',').map((s) => s.trim()).filter(Boolean);

export const config = {
  port: Number(process.env.PORT || 3000),
  databaseUrl: process.env.DATABASE_URL,
  jwtSecret: process.env.JWT_SECRET,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '30d',
  // iOS bundle IDs allowed as the audience of Apple identity tokens.
  appleBundleIds: list(process.env.APPLE_BUNDLE_IDS),
  // Google OAuth client IDs allowed as the audience of Google ID tokens.
  googleClientIds: list(process.env.GOOGLE_CLIENT_IDS),
  corsOrigins: list(process.env.CORS_ORIGINS),
  // Sign in with Apple key, used only to revoke Apple tokens on account deletion.
  appleTeamId: process.env.APPLE_TEAM_ID || '',
  appleKeyId: process.env.APPLE_KEY_ID || '',
  applePrivateKey: process.env.APPLE_PRIVATE_KEY || '',
  // Shown on the terms and privacy pages.
  supportEmail: process.env.SUPPORT_EMAIL || '',
};

export const assertConfig = () => {
  const missing = ['databaseUrl', 'jwtSecret'].filter((k) => !config[k]);
  if (missing.length) throw new Error(`Missing config: ${missing.join(', ')} (set DATABASE_URL and JWT_SECRET)`);
  if (config.jwtSecret.length < 32) throw new Error('JWT_SECRET must be at least 32 characters');
};
