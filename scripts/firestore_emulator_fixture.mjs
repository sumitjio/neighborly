import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';

const auth = 'http://127.0.0.1:9099';
const base = 'projects/demo-neighborly/databases/(default)/documents';
const db = `http://127.0.0.1:8080/v1/${base}`;
const id = () => randomBytes(10).toString('hex');
const text = (stringValue) => ({ stringValue });
const time = (fieldPath) => ({ fieldPath, setToServerValue: 'REQUEST_TIME' });

async function request(url, { body, token, status = 200 } = {}) {
  const result = await fetch(url, {
    method: body ? 'POST' : 'GET',
    headers: {
      ...(body ? { 'Content-Type': 'application/json' } : {}),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await result.json();
  assert.equal(result.status, status, `${url} returned ${result.status}: ${JSON.stringify(data)}`);
  return data;
}

const identity = (verb, body) => request(
  `${auth}/identitytoolkit.googleapis.com/v1/accounts:${verb}?key=emulator-only`,
  { body },
);

async function account(name) {
  const email = `${randomUUID()}@example.test`;
  const credentials = { email, password: 'neighborly-emulator-password', returnSecureToken: true };
  const created = await identity('signUp', credentials);
  await identity('sendOobCode', { requestType: 'VERIFY_EMAIL', idToken: created.idToken });
  const codes = await request(`${auth}/emulator/v1/projects/demo-neighborly/oobCodes`);
  const code = codes.oobCodes.find((item) => item.email === email && item.requestType === 'VERIFY_EMAIL');
  await identity('update', { oobCode: code.oobCode });
  const { localId: uid, idToken: token } = await identity('signInWithPassword', credentials);
  const user = { uid, token, name };
  await commit(user, [write(`users/${uid}`, {
    displayName: text(name), bio: text(''), avatarPath: { nullValue: null },
  }, ['createdAt', 'updatedAt'])]);
  return user;
}

function write(path, fields, timestamps = [], partial = false) {
  return {
    update: { name: `${base}/${path}`, fields },
    ...(partial ? { updateMask: { fieldPaths: Object.keys(fields) } } : {}),
    updateTransforms: timestamps.map(time),
  };
}

const commit = (user, writes, status = 200) => request(`${db}:commit`, {
  body: { writes }, token: user.token, status,
});

const query = (user, collection, filters, limit, status = 200, descendants = false) =>
  request(`${db}:runQuery`, {
    token: user.token,
    status,
    body: {
      structuredQuery: {
        from: [{ collectionId: collection, allDescendants: descendants }],
        where: { compositeFilter: {
          op: 'AND', filters: filters.map(([fieldPath, value]) => ({
            fieldFilter: { field: { fieldPath }, op: 'EQUAL', value: text(value) },
          })),
        } },
        limit,
      },
    },
  });

const community = (cid, user, access) => write(`communities/${cid}`, {
  name: text('Garden Neighbors'),
  area: text('Riverside'),
  areaKey: text('riverside'),
  description: text('A neighborhood gardening community.'),
  ownerId: text(user.uid),
  access: text(access),
}, ['createdAt']);

const member = (cid, user, role) => write(`communities/${cid}/members/${user.uid}`, {
  uid: text(user.uid),
  communityId: text(cid),
  displayName: text(user.name),
  role: text(role),
}, ['joinedAt']);

const joinRequest = (cid, user) => write(`community_membership_requests/${cid}_${user.uid}`, {
  uid: text(user.uid),
  communityId: text(cid),
  displayName: text(user.name),
  status: text('pending'),
}, ['submittedAt']);

const review = (cid, user, reviewer, status) => write(
  `community_membership_requests/${cid}_${user.uid}`,
  { status: text(status), reviewedBy: text(reviewer.uid) },
  ['reviewedAt'],
  true,
);

const role = (cid, user, value) => write(
  `communities/${cid}/members/${user.uid}`, { role: text(value) }, [], true,
);

export { account, commit, community, db, id, member, query, request, text, write, joinRequest, review, role };
