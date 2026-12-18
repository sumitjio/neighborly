import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { db, query, request } from './firestore_emulator_fixture.mjs';

const seed = fileURLToPath(new URL('./seed_demo.mjs', import.meta.url));
for (let i = 0; i < 2; i++) {
  const result = spawnSync(process.execPath, [seed], { stdio: 'inherit' });
  if (result.error) throw result.error;
  assert.equal(result.status, 0);
}

async function signIn(email) {
  const response = await request('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=emulator-only', {
    body: { email, password: 'neighborly-demo-only', returnSecureToken: true },
  });
  return { uid: response.localId, token: response.idToken };
}

const member = await signIn('maya@example.test');
const admin = await signIn('admin@example.test');
const profile = await request(`${db}/users/${member.uid}`, { token: member.token });
assert.equal(profile.fields.displayName.stringValue, 'Maya Patel');
const memberships = await query(member, 'members', [['uid', member.uid]], 60, 200, true);
const communityId = memberships.find((record) => record.document)?.document.fields.communityId.stringValue;
const messages = await query(member, 'posts', [['communityId', communityId]], 20);
assert.equal(messages.filter((entry) => entry.document).length, 4);

const overview = await request('http://127.0.0.1:5001/demo-neighborly/us-central1/adminOverview', {
  token: admin.token, body: { data: {} },
});
assert.ok(overview.result.users >= 5);
assert.ok(overview.result.posts >= 4);
await request('http://127.0.0.1:5001/demo-neighborly/us-central1/adminOverview', {
  token: member.token, body: { data: {} }, status: 403,
});
console.log('Portfolio demo passed: repeatable seeding, member sign-in, community feed, and admin claim enforcement.');
