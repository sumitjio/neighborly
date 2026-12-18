import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

import { account, commit, community, db, id, member, query, request, text, write } from './firestore_emulator_fixture.mjs';

const owner = await account('Feed Owner');
const neighbor = await account('Feed Neighbor');
const outsider = await account('Unjoined Neighbor');
const cid = id();
const pid = id();
const commentId = id();
const replyId = id();
const nullField = { nullValue: null };
const int = (number) => ({ integerValue: String(number) });
const post = `posts/${pid}`;

await commit(owner, [community(cid, owner, 'open'), member(cid, owner, 'owner')]);
await commit(neighbor, [member(cid, neighbor, 'member')]);

const imagePath = `post-images/${cid}/${pid}/${owner.uid}_${randomUUID()}.jpg`;
const storage = 'http://127.0.0.1:9199/v0/b/demo-neighborly.appspot.com/o';
const objectUrl = `${storage}/${encodeURIComponent(imagePath)}`;
const boundary = 'neighborly-post-fixture';

async function upload(user, path, status) {
  const type = 'image/jpeg';
  const start = Buffer.from(
    `--${boundary}\r\nContent-Type: application/json; charset=utf-8\r\n\r\n` +
    `${JSON.stringify({ name: path, contentType: type })}\r\n` +
    `--${boundary}\r\nContent-Type: ${type}\r\n\r\n`,
  );
  const end = Buffer.from(`\r\n--${boundary}--\r\n`);
  const response = await fetch(`${storage}?name=${encodeURIComponent(path)}`, {
    method: 'POST',
    headers: {
      Authorization: `Firebase ${user.token}`,
      'Content-Type': `multipart/related; boundary=${boundary}`,
      'X-Goog-Upload-Protocol': 'multipart',
    },
    body: Buffer.concat([start, Buffer.from([255, 216, 255, 217]), end]),
  });
  assert.equal(response.status, status, await response.text());
}

async function checkImage(user, status) {
  const response = await fetch(objectUrl, { headers: { Authorization: `Firebase ${user.token}` } });
  assert.equal(response.status, status, await response.text());
}

await upload(outsider, `post-images/${cid}/${pid}/${outsider.uid}_${randomUUID()}.jpg`, 403);
await upload(neighbor, imagePath, 403);
await upload(owner, imagePath, 200);
await checkImage(owner, 403);

const entry = write(post, {
  communityId: text(cid),
  authorId: text(owner.uid),
  author: text(owner.name),
  category: text('announcement'),
  text: text('Seed swap on Saturday.'),
  likes: int(0),
  imagePath: text(imagePath),
}, ['createdAt']);

await commit(neighbor, [entry], 403);
await commit(owner, [entry]);
await checkImage(neighbor, 200);
await checkImage(outsider, 403);

await request(`${db}/${post}`, { token: outsider.token, status: 403 });
const feedFilter = [['communityId', cid], ['category', 'announcement']];
const posts = await query(neighbor, 'posts', feedFilter, 20);
assert.equal(posts.filter((item) => item.document).length, 1);
await query(outsider, 'posts', feedFilter, 20, 403);

const likePath = `${post}/likes/${neighbor.uid}`;
const like = write(likePath, {}, ['createdAt']);
await commit(neighbor, [like], 403);
const count = (amount) => write(post, { likes: int(amount) }, [], true);
await commit(neighbor, [count(1)], 403);
await commit(neighbor, [like, count(1)]);
await commit(owner, [count(20)], 403);
await commit(neighbor, [{ delete: `projects/demo-neighborly/databases/(default)/documents/${likePath}` }, count(0)]);

const comment = (comment, user, parentId) => write(`${post}/comments/${comment}`, {
  authorId: text(user.uid),
  author: text(user.name),
  text: text('I can bring basil.'),
  parentId: parentId == null ? nullField : text(parentId),
}, ['createdAt']);
await commit(outsider, [comment(id(), outsider, null)], 403);
await commit(neighbor, [comment(commentId, neighbor, null)]);
await commit(owner, [comment(replyId, owner, commentId)]);
await commit(neighbor, [comment(id(), neighbor, replyId)], 403);
await request(`${db}/${post}/comments/${commentId}`, { token: outsider.token, status: 403 });
await request(`${db}/${post}/comments/${replyId}`, { token: neighbor.token });

const reportId = `post_${pid}_${neighbor.uid}`;
const report = (status) => write(`reports/${reportId}`, {
  targetType: text('post'),
  targetId: text(pid),
  reporterId: text(neighbor.uid),
  reason: text('spam'),
  status: text(status),
}, ['createdAt']);
await commit(neighbor, [report('approved')], 403);
await commit(neighbor, [report('pending')]);
await request(`${db}/reports/${reportId}`, { token: owner.token, status: 403 });
const deletePost = { delete: `projects/demo-neighborly/databases/(default)/documents/${post}` };
await commit(neighbor, [deletePost], 403);
await commit(owner, [deletePost]);
await request(`${db}/${post}/comments/${commentId}`, { token: neighbor.token, status: 403 });
await checkImage(neighbor, 403);
console.log('Phase 3 emulators passed: private feed and photos, post categories, comments and replies, atomic likes, reporting, and deletion.');
