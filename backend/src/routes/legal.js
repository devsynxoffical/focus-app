import { Router } from 'express';
import { config } from '../config.js';

// Public Terms of Use and Privacy Policy pages, linked from the app and
// from App Store Connect.

const APP = 'Study Savior';
const UPDATED = '31 December 2026';

const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

const contact = () =>
  config.supportEmail
    ? `email <a href="mailto:${esc(config.supportEmail)}">${esc(config.supportEmail)}</a>`
    : 'use the contact link on the App Store page';

const page = (title, body) => `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title} - ${APP}</title>
<style>
body{font:16px/1.6 -apple-system,system-ui,sans-serif;max-width:720px;margin:0 auto;padding:24px;color:#1b1b1b}
h1{font-size:28px}h2{font-size:19px;margin-top:28px}
@media (prefers-color-scheme:dark){body{background:#0b1226;color:#f4ead5}a{color:#f1d27a}}
</style></head><body><h1>${title}</h1><p><em>Last updated ${UPDATED}</em></p>${body}</body></html>`;

const privacy = () =>
  page(
    'Privacy Policy',
    `<p>${APP} is a focus timer game made by DEVSYNX. This policy explains what the app stores and why.</p>
<h2>What we store</h2>
<ul>
<li><strong>Account:</strong> your email address and, if you sign up with email, a hashed password. If you use Sign in with Apple or Google, we store the account ID they give us and the email they share.</li>
<li><strong>Player name:</strong> a made-up name such as "Brave Falcon 27", which you can change. It is shown on the leaderboard.</li>
<li><strong>Game data:</strong> your focus sessions (start time, length, result), gold, gems, chests and the buildings in your realm.</li>
</ul>
<h2>What we do not collect</h2>
<p>No location, contacts, photos, advertising ID or tracking. There are no ads. The apps you choose to block are picked in Apple's Screen Time screen and stay on your iPhone: the app only receives tokens from Apple and cannot see which apps they are.</p>
<h2>Why</h2>
<p>Only to run the app: to sign you in, keep your progress, and show the leaderboard. We do not sell or share your data.</p>
<h2>Where it is stored</h2>
<p>On our server hosted by Railway. Apple and Google handle their sign-in under their own privacy policies.</p>
<h2>Deleting your data</h2>
<p>Profile, then Delete account, removes your account and all its data at once. If you used Sign in with Apple, we also revoke the app's access to your Apple ID.</p>
<h2>Children</h2>
<p>The app is not directed at children under 13.</p>
<h2>Contact</h2>
<p>For questions, ${contact()}.</p>`
  );

const terms = () =>
  page(
    'Terms of Use',
    `<p>By using ${APP} you agree to these terms.</p>
<h2>The app</h2>
<p>${APP} helps you focus by turning focus time into gold for a game kingdom. Gold, gems, chests and buildings have no money value and cannot be bought, sold or exchanged.</p>
<h2>Your account</h2>
<p>Keep your sign-in safe. You are responsible for what happens in your account. You can delete it at any time in Profile.</p>
<h2>Fair play</h2>
<p>Do not cheat, attack the service, or use offensive player names. We may rename or remove names and suspend accounts that break these rules.</p>
<h2>App blocking</h2>
<p>Blocking uses Apple's Screen Time and depends on your permission and your settings. We cannot promise that every distraction is blocked.</p>
<h2>No warranty</h2>
<p>The app is provided as is. To the extent the law allows, DEVSYNX is not liable for indirect losses from using it.</p>
<h2>Changes</h2>
<p>We may update these terms; the date above shows the latest version.</p>
<h2>Contact</h2>
<p>For questions, ${contact()}.</p>
<p>Apple's standard Licensed Application End User License Agreement also applies to the iOS app.</p>`
  );

export const legalRoutes = () => {
  const r = Router();
  r.get('/privacy', (_req, res) => res.type('html').send(privacy()));
  r.get('/terms', (_req, res) => res.type('html').send(terms()));
  return r;
};
