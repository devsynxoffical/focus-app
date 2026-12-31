import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { setup } from './helpers.js';

let h;
before(async () => { h = await setup(); });
after(async () => { await h.pool.end(); });

const focus = async (auth, minutes, elapsed = minutes) => {
  const s = await h.api.post('/v1/focus/start').set(auth).send({ plannedMinutes: minutes });
  assert.equal(s.status, 201, JSON.stringify(s.body));
  h.advance(elapsed);
  const f = await h.api.post(`/v1/focus/${s.body.session.id}/finish`).set(auth);
  assert.equal(f.status, 200, JSON.stringify(f.body));
  return f.body;
};

test('register, login, wrong password, duplicate email', async () => {
  const r = await h.api.post('/v1/auth/register').send({ email: 'A@Ex.com', password: 'password123', name: 'Ann' });
  assert.equal(r.status, 201);
  assert.equal(r.body.user.email, 'a@ex.com');
  assert.equal((await h.api.post('/v1/auth/register').send({ email: 'a@ex.com', password: 'password123' })).status, 409);
  assert.equal((await h.api.post('/v1/auth/login').send({ email: 'a@ex.com', password: 'nope-nope' })).status, 401);
  const ok = await h.api.post('/v1/auth/login').send({ email: 'A@ex.com', password: 'password123' });
  assert.equal(ok.status, 200);
  assert.ok(ok.body.token);
  assert.equal((await h.api.post('/v1/auth/register').send({ email: 'bad', password: 'x' })).status, 400);
});

test('protected routes need a valid token', async () => {
  assert.equal((await h.api.get('/v1/me')).status, 401);
  assert.equal((await h.api.get('/v1/me').set({ Authorization: 'Bearer junk' })).status, 401);
});

test('apple and google sign-in create, reuse and link accounts', async () => {
  const a1 = await h.api.post('/v1/auth/apple').send({ identityToken: 'apple:sub1:apple@ex.com', name: 'Ap' });
  const a2 = await h.api.post('/v1/auth/apple').send({ identityToken: 'apple:sub1' });
  assert.equal(a1.status, 200);
  assert.equal(a1.body.user.id, a2.body.user.id);
  assert.equal((await h.api.post('/v1/auth/apple').send({ identityToken: 'forged' })).status, 401);
  // Google with the same verified email links to the same account.
  const g = await h.api.post('/v1/auth/google').send({ idToken: 'google:gsub1:apple@ex.com' });
  assert.equal(g.body.user.id, a1.body.user.id);
  assert.equal((await h.api.post('/v1/auth/google').send({ idToken: 'forged' })).status, 401);
});

test('completed session pays coins with bonus; early finish pays half', async () => {
  const { auth } = await h.signUp();
  const done = await focus(auth, 25);
  assert.equal(done.session.status, 'completed');
  assert.equal(done.session.minutes, 25);
  assert.equal(done.session.coinsEarned, 60); // 25 * 2 * 1.2
  const early = await focus(auth, 30, 10);
  assert.equal(early.session.status, 'abandoned');
  assert.equal(early.session.coinsEarned, 10); // 10 * 2 / 2
  assert.equal(early.user.coins, 70);
  assert.equal(early.user.chestProgress, 25); // abandoned time does not count toward chests
});

test('only one running session; cannot finish twice or someone else’s', async () => {
  const a = await h.signUp();
  const b = await h.signUp();
  const s = await h.api.post('/v1/focus/start').set(a.auth).send({ plannedMinutes: 10 });
  assert.equal((await h.api.post('/v1/focus/start').set(a.auth).send({ plannedMinutes: 10 })).status, 409);
  assert.equal((await h.api.get('/v1/focus/active').set(a.auth)).body.session.id, s.body.session.id);
  assert.equal((await h.api.post(`/v1/focus/${s.body.session.id}/finish`).set(b.auth)).status, 404);
  h.advance(10);
  assert.equal((await h.api.post(`/v1/focus/${s.body.session.id}/finish`).set(a.auth)).status, 200);
  assert.equal((await h.api.post(`/v1/focus/${s.body.session.id}/finish`).set(a.auth)).status, 404);
  assert.equal((await h.api.post('/v1/focus/start').set(a.auth).send({ plannedMinutes: 2 })).status, 400);
});

test('late finish is capped at the planned length', async () => {
  const { auth } = await h.signUp();
  const r = await focus(auth, 20, 500);
  assert.equal(r.session.minutes, 20);
  assert.equal(r.session.coinsEarned, 48);
});

test('every 60 focused minutes earns a chest; opening pays out', async () => {
  const { auth } = await h.signUp();
  await focus(auth, 45);
  const r = await focus(auth, 45);
  assert.equal(r.chestsEarned, 1);
  assert.equal(r.user.chestProgress, 30);
  const list = await h.api.get('/v1/chests').set(auth);
  const chest = list.body.chests.find((c) => !c.openedAt);
  h.setRolls([0.5, 0.0, 0.01, 0.0]); // coins 100, gems 1, epic item
  const opened = await h.api.post(`/v1/chests/${chest.id}/open`).set(auth);
  assert.equal(opened.status, 200);
  assert.deepEqual(opened.body.reward, { coins: 100, gems: 1, item: { key: 'statue', name: 'Statue', rarity: 'epic' } });
  assert.equal((await h.api.post(`/v1/chests/${chest.id}/open`).set(auth)).status, 404);
  const realm = await h.api.get('/v1/realm').set(auth);
  assert.deepEqual(realm.body.inventory, [{ key: 'statue', name: 'Statue', quantity: 1 }]);
});

test('realm: build, funds, tiles, locks, upgrade, decorations', async () => {
  const { auth } = await h.signUp();
  assert.equal((await h.api.post('/v1/realm/build').set(auth).send({ key: 'cottage', x: 0, y: 0 })).status, 400); // no coins
  await focus(auth, 100); // 240 coins
  const b = await h.api.post('/v1/realm/build').set(auth).send({ key: 'cottage', x: 0, y: 0 });
  assert.equal(b.status, 201);
  assert.equal(b.body.user.coins, 180);
  assert.equal((await h.api.post('/v1/realm/build').set(auth).send({ key: 'farm', x: 0, y: 0 })).status, 409);
  assert.equal((await h.api.post('/v1/realm/build').set(auth).send({ key: 'farm', x: 9, y: 0 })).status, 400);
  assert.equal((await h.api.post('/v1/realm/build').set(auth).send({ key: 'well', x: 1, y: 0 })).status, 400); // locked
  const up = await h.api.post(`/v1/realm/${b.body.placement.id}/upgrade`).set(auth);
  assert.equal(up.body.placement.level, 2);
  assert.equal(up.body.user.coins, 60);
  const well = await h.api.post('/v1/realm/build').set(auth).send({ key: 'well', x: 1, y: 0 });
  assert.equal(well.status, 400); // unlocked now but 120 coins needed
  assert.equal(well.body.error.code, 'insufficient_funds');
  assert.equal((await h.api.post('/v1/realm/place').set(auth).send({ itemKey: 'statue', x: 2, y: 2 })).status, 400);
  const mv = await h.api.post(`/v1/realm/${b.body.placement.id}/move`).set(auth).send({ x: 3, y: 3 });
  assert.equal(mv.body.placement.x, 3);
});

test('leaderboard ranks completed minutes and hides emails', async () => {
  const a = await h.signUp(undefined, 'Top');
  const b = await h.signUp();
  await focus(a.auth, 180);
  await focus(b.auth, 5);
  const lb = await h.api.get('/v1/leaderboard?period=week').set(b.auth);
  assert.equal(lb.status, 200);
  assert.equal(lb.body.entries[0].name, 'Top');
  assert.ok(lb.body.me.rank > 1);
  assert.ok(!JSON.stringify(lb.body).includes('@'));
});

test('profile stats, rename, streak, delete account removes everything', async () => {
  const { auth } = await h.signUp();
  await focus(auth, 30);
  h.advance(24 * 60);
  await focus(auth, 30);
  const me = await h.api.get('/v1/me').set(auth);
  assert.equal(me.body.stats.totalMinutes, 60);
  assert.equal(me.body.stats.streakDays, 2);
  assert.equal((await h.api.patch('/v1/me').set(auth).send({ name: 'New' })).body.user.name, 'New');
  assert.equal((await h.api.delete('/v1/me').set(auth)).status, 204);
  assert.equal((await h.api.get('/v1/me').set(auth)).status, 401);
  const left = await h.pool.query('SELECT COUNT(*)::int AS n FROM focus_sessions WHERE user_id = $1', [me.body.user.id]);
  assert.equal(left.rows[0].n, 0);
});

test('a verified Apple or Google email takes over an unverified email account', async () => {
  // Someone registers another person's email with a password first.
  const squatter = await h.signUp('victim@ex.com');
  const a = await h.api.post('/v1/auth/apple').send({ identityToken: 'apple:victimsub:victim@ex.com' });
  assert.equal(a.status, 200);
  // The squatter's session and password stop working.
  assert.equal((await h.api.get('/v1/me').set(squatter.auth)).status, 401);
  const login = await h.api.post('/v1/auth/login').send({ email: 'victim@ex.com', password: 'password123' });
  assert.equal(login.status, 401);
  // The real owner keeps access.
  assert.equal((await h.api.get('/v1/me').set({ Authorization: `Bearer ${a.body.token}` })).status, 200);
});

test('Apple and Google sign-ups get a made-up public name', async () => {
  const a = await h.api.post('/v1/auth/apple').send({ identityToken: 'apple:namesub:named@ex.com', name: 'Real Person' });
  assert.notEqual(a.body.user.name, 'Real Person');
  assert.match(a.body.user.name, /^[A-Z][a-z]+ [A-Z][a-z]+ \d{2}$/);
  const g = await h.api.post('/v1/auth/google').send({ idToken: 'google:gnamesub:gnamed@ex.com' });
  assert.notEqual(g.body.user.name, 'G User');
  const e = await h.signUp();
  assert.ok(e.user.name.length > 0);
});

test('deleting an Apple account revokes the Apple token', async () => {
  const a = await h.api.post('/v1/auth/apple').send({ identityToken: 'apple:revsub', authorizationCode: 'code1' });
  assert.equal(a.status, 200);
  assert.deepEqual(h.appleCalls.at(-1), ['exchange', 'code1', 'com.example.focus']);
  const del = await h.api.delete('/v1/me').set({ Authorization: `Bearer ${a.body.token}` });
  assert.equal(del.status, 204);
  assert.deepEqual(h.appleCalls.at(-1), ['revoke', 'refresh-code1', 'com.example.focus']);
});

test('terms and privacy pages are public', async () => {
  const p = await h.api.get('/privacy');
  assert.equal(p.status, 200);
  assert.match(p.text, /Privacy Policy/);
  assert.equal((await h.api.get('/terms')).status, 200);
});
