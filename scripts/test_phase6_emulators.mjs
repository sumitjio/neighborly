import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

import { account, commit, community, db, id, member, request, text, write } from './firestore_emulator_fixture.mjs';

const require = createRequire(new URL('../functions/package.json', import.meta.url));
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
initializeApp({ projectId: 'demo-neighborly' });
const auth = getAuth();

const operator = await account('Emulator Operator');
const memberUser = await account('Emulator Member');
const author = await account('Emulator Author');
await auth.setCustomUserClaims(operator.uid, { admin: true });
const record = await auth.getUser(operator.uid);
const session = await request(
  'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=emulator-only',
  { body: { email: record.email, password: 'neighborly-emulator-password', returnSecureToken: true } },
);
const operatorToken = session.idToken;
const invoke = async (name, token, data = {}, status = 200) => {
  const result = await request(`http://127.0.0.1:5001/demo-neighborly/us-central1/${name}`, {
    body: { data }, token, status,
  });
  return result.result;
};

await invoke('adminOverview', memberUser.token, {}, 403);
await invoke('adminOverview', operator.token, {}, 403);
const dashboard = await invoke('adminOverview', operatorToken);
assert.ok(dashboard.users >= 3);

const search = await invoke('adminListUsers', operatorToken, { search: record.email });
assert.equal(search.rows[0].id, operator.uid);
assert.equal(search.rows[0].admin, true);

const cid = id();
const pid = id();
const postPath = `posts/${pid}`;
await commit(author, [community(cid, author, 'open'), member(cid, author, 'owner')]);
await commit(memberUser, [member(cid, memberUser, 'member')]);
await commit(author, [write(postPath, {
  communityId: text(cid), authorId: text(author.uid), author: text(author.name),
  category: text('update'), text: text('An example post under review.'),
  likes: { integerValue: '0' }, imagePath: { nullValue: null },
}, ['createdAt'])]);
const reportId = `post_${pid}_${memberUser.uid}`;
await commit(memberUser, [write(`reports/${reportId}`, {
  targetType: text('post'), targetId: text(pid), reporterId: text(memberUser.uid),
  reason: text('spam'), status: text('pending'),
}, ['createdAt'])]);

await invoke('adminListRecords', author.token, { table: 'reports' }, 403);
const preview = await invoke('adminPostDetails', operatorToken, { id: pid });
assert.equal(preview.found, true);
assert.equal(preview.text, 'An example post under review.');

await invoke('adminUpdateCommunity', operatorToken, { id: cid, name: 'Updated Neighbors', description: 'Edited by an admin.' });
const updated = await request(`${db}/communities/${cid}`, { token: author.token });
assert.equal(updated.fields.name.stringValue, 'Updated Neighbors');

const reports = await invoke('adminListRecords', operatorToken, { table: 'reports', search: reportId, status: 'pending' });
assert.equal(reports.rows[0].status, 'pending');
await invoke('adminReviewReport', operatorToken, { id: reportId, decision: 'removePost', note: 'Removed in emulator integration test.' });
const reviewed = await request(`${db}/reports/${reportId}`, { token: memberUser.token });
assert.equal(reviewed.fields.status.stringValue, 'resolved');
await request(`${db}/${postPath}`, { token: author.token, status: 403 });

await invoke('adminChangeAccount', memberUser.token, { id: author.uid, disabled: true }, 403);
await invoke('adminChangeAccount', operatorToken, { id: operator.uid, disabled: true }, 400);
await invoke('adminChangeAccount', operatorToken, { id: author.uid, disabled: true });
assert.equal((await auth.getUser(author.uid)).disabled, true);
await request(`${db}/users/${author.uid}`, { token: author.token, status: 403 });
await invoke('adminChangeAccount', operatorToken, { id: author.uid, disabled: false });
assert.equal((await auth.getUser(author.uid)).disabled, false);

const audit = await invoke('adminListRecords', operatorToken, { table: 'audit' });
assert.ok(audit.rows.some((row) => row.subject === reportId && row.action === 'report.removePost'));
assert.ok(audit.rows.some((row) => row.subject === author.uid && row.action === 'account.suspend'));
assert.ok(audit.rows.some((row) => row.subject === author.uid && row.action === 'account.reinstate'));

await auth.setCustomUserClaims(operator.uid, { admin: false });
await invoke('adminOverview', operatorToken, {}, 403);
console.log('Phase 6 emulators passed: Admin-only callables, claim revocation, account suspension, reporting, moderation, and audit events.');
