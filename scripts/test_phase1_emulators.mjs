import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

const project = 'demo-neighborly';
const auth = 'http://127.0.0.1:9099';
const identity = `${auth}/identitytoolkit.googleapis.com/v1/accounts:`;
const database = `projects/${project}/databases/(default)/documents`;
const firestore = `http://127.0.0.1:8080/v1/${database}`;
const storage = `http://127.0.0.1:9199/v0/b/${project}.appspot.com/o`;
const key = '?key=emulator-only';
const password = 'neighborly-emulator-password';
const ownerEmail = `owner-${randomUUID()}@example.test`;
const strangerEmail = `stranger-${randomUUID()}@example.test`;

async function check(url, options, allowed) {
  const response = await fetch(url, options);
  const body = await response.text();
  if (!allowed.includes(response.status)) {
    throw new Error(`${options?.method ?? 'GET'} ${url} returned ${response.status}; expected ${allowed}. ${body}`);
  }
  return body ? JSON.parse(body) : null;
}

function post(url, body, idToken, status = [200]) {
  return check(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      ...(idToken ? { Authorization: `Bearer ${idToken}` } : {}),
    },
    body: JSON.stringify(body),
  }, status);
}

function profileGet(uid, idToken, status) {
  return check(`${firestore}/users/${uid}`, {
    headers: idToken ? { Authorization: `Bearer ${idToken}` } : {},
  }, status);
}

async function oob(email, type) {
  const list = await check(`${auth}/emulator/v1/projects/${project}/oobCodes`, {}, [200]);
  const match = list.oobCodes.find((entry) => entry.email === email && entry.requestType === type);
  assert.ok(match, `No ${type} link for ${email}`);
  return match.oobCode;
}

async function verify(account, email) {
  await post(`${identity}sendOobCode${key}`, { requestType: 'VERIFY_EMAIL', idToken: account.idToken });
  const code = await oob(email, 'VERIFY_EMAIL');
  await post(`${identity}update${key}`, { oobCode: code });
  return post(`${identity}signInWithPassword${key}`, { email, password, returnSecureToken: true });
}

function saveProfile(uid, idToken, fields, create, status = [200]) {
  const timestamp = (fieldPath) => ({ fieldPath, setToServerValue: 'REQUEST_TIME' });
  const transforms = [timestamp('updatedAt')];
  if (create) transforms.push(timestamp('createdAt'));
  return post(`${firestore}:commit`, {
    writes: [{
      update: { name: `${database}/users/${uid}`, fields },
      updateMask: { fieldPaths: Object.keys(fields) },
      updateTransforms: transforms,
    }],
  }, idToken, status);
}

const owner = await post(`${identity}signUp${key}`, { email: ownerEmail, password, returnSecureToken: true });
const stranger = await post(`${identity}signUp${key}`, { email: strangerEmail, password, returnSecureToken: true });
const profile = {
  displayName: { stringValue: 'Dana Hill' },
  bio: { stringValue: 'I grow herbs.' },
  avatarPath: { nullValue: null },
};
await saveProfile(owner.localId, owner.idToken, profile, true, [403]);
const verified = await verify(owner, ownerEmail);
const other = await verify(stranger, strangerEmail);

await saveProfile(owner.localId, verified.idToken, profile, true);
const created = await profileGet(owner.localId, verified.idToken, [200]);
assert.equal(created.fields.displayName.stringValue, 'Dana Hill');
assert.ok(created.fields.createdAt.timestampValue);
await profileGet(owner.localId, undefined, [403]);
await profileGet(owner.localId, other.idToken, [403]);
await saveProfile(owner.localId, other.idToken, profile, false, [403]);
await saveProfile(owner.localId, verified.idToken, { role: { stringValue: 'admin' } }, false, [403]);
await saveProfile(owner.localId, verified.idToken, { displayName: { stringValue: ' ' } }, false, [403]);
await saveProfile(owner.localId, verified.idToken, { bio: { stringValue: 'x'.repeat(241) } }, false, [403]);
await saveProfile(owner.localId, verified.idToken, { bio: { stringValue: 'I grow tomatoes.' } }, false);
const changed = await profileGet(owner.localId, verified.idToken, [200]);
assert.equal(changed.fields.bio.stringValue, 'I grow tomatoes.');
assert.equal(changed.fields.createdAt.timestampValue, created.fields.createdAt.timestampValue);

const avatarPath = `avatars/${owner.localId}/${randomUUID()}.jpg`;
const encodedPath = encodeURIComponent(avatarPath);
const metadataUrl = `${storage}/${encodedPath}`;
const firebaseAuth = (token) => ({ Authorization: `Firebase ${token}` });
function upload(token, type, status) {
  const boundary = 'neighborly-avatar-fixture';
  const start = Buffer.from(
    `--${boundary}\r\nContent-Type: application/json; charset=utf-8\r\n\r\n` +
    `${JSON.stringify({ name: avatarPath, contentType: type })}\r\n` +
    `--${boundary}\r\nContent-Type: ${type}\r\n\r\n`,
  );
  const end = Buffer.from(`\r\n--${boundary}--\r\n`);
  return check(`${storage}?uploadType=multipart&name=${encodedPath}`, {
    method: 'POST',
    headers: {
      'Content-Type': `multipart/related; boundary=${boundary}`,
      'X-Goog-Upload-Protocol': 'multipart',
      ...firebaseAuth(token),
    },
    body: Buffer.concat([start, Buffer.from([255, 216, 255, 217]), end]),
  }, status);
}
await upload(other.idToken, 'image/jpeg', [403]);
await upload(verified.idToken, 'image/png', [403]);
await upload(verified.idToken, 'image/jpeg', [200]);
await upload(verified.idToken, 'image/jpeg', [403]);
await check(metadataUrl, { headers: firebaseAuth(verified.idToken) }, [200]);
await check(metadataUrl, { headers: firebaseAuth(other.idToken) }, [403]);
await saveProfile(owner.localId, verified.idToken, { avatarPath: { stringValue: avatarPath } }, false);

await post(`${identity}sendOobCode${key}`, { requestType: 'PASSWORD_RESET', email: ownerEmail });
const newPassword = 'neighborly-emulator-new-password';
await post(`${identity}resetPassword${key}`, {
  oobCode: await oob(ownerEmail, 'PASSWORD_RESET'),
  newPassword,
});
await post(`${identity}signInWithPassword${key}`, { email: ownerEmail, password, returnSecureToken: true }, null, [400]);
await post(`${identity}signInWithPassword${key}`, {
  email: ownerEmail,
  password: newPassword,
  returnSecureToken: true,
});
console.log('Phase 1 emulators passed: email verification, password reset, profile writes, owner isolation, and avatar rules.');
