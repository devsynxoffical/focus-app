CREATE TABLE IF NOT EXISTS users (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email          text UNIQUE,
  password_hash  text,
  name           text NOT NULL DEFAULT '',
  apple_sub      text UNIQUE,
  google_sub     text UNIQUE,
  coins          integer NOT NULL DEFAULT 0 CHECK (coins >= 0),
  gems           integer NOT NULL DEFAULT 0 CHECK (gems >= 0),
  chest_progress integer NOT NULL DEFAULT 0,
  created_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS focus_sessions (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  planned_minutes integer NOT NULL,
  started_at      timestamptz NOT NULL,
  ended_at        timestamptz,
  minutes         integer NOT NULL DEFAULT 0,
  status          text NOT NULL DEFAULT 'active' CHECK (status IN ('active','completed','abandoned')),
  coins_earned    integer NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX IF NOT EXISTS one_active_session ON focus_sessions(user_id) WHERE status = 'active';
CREATE INDEX IF NOT EXISTS sessions_by_end ON focus_sessions(ended_at) WHERE status = 'completed';

CREATE TABLE IF NOT EXISTS chests (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id   uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  earned_at timestamptz NOT NULL DEFAULT now(),
  opened_at timestamptz,
  reward    jsonb
);

CREATE TABLE IF NOT EXISTS inventory (
  user_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  item_key text NOT NULL,
  quantity integer NOT NULL CHECK (quantity >= 0),
  PRIMARY KEY (user_id, item_key)
);

CREATE TABLE IF NOT EXISTS placements (
  id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind    text NOT NULL CHECK (kind IN ('building','decoration')),
  key     text NOT NULL,
  level   integer NOT NULL DEFAULT 1,
  x       integer NOT NULL,
  y       integer NOT NULL,
  UNIQUE (user_id, x, y)
);

-- Added after launch: bumping token_version signs out every device;
-- the Apple refresh token lets account deletion revoke Sign in with Apple.
ALTER TABLE users ADD COLUMN IF NOT EXISTS token_version integer NOT NULL DEFAULT 0;
ALTER TABLE users ADD COLUMN IF NOT EXISTS apple_refresh_token text;
ALTER TABLE users ADD COLUMN IF NOT EXISTS apple_client_id text;
