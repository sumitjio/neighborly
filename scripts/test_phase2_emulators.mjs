import assert from 'node:assert/strict';
import { account, commit, community, db, id, member, query, request, text, write, joinRequest, review, role } from './firestore_emulator_fixture.mjs';

const owner = await account('Garden Owner');
const applicant = await account('Garden Applicant');
const neighbor = await account('Garden Neighbor');
const gated = id();
const open = id();

await commit(owner, [community(gated, owner, 'approval')], 403);
await commit(owner, [community(gated, owner, 'approval'), member(gated, owner, 'owner')]);
await commit(owner, [community(open, owner, 'open'), member(open, owner, 'owner')]);

const directory = await query(applicant, 'communities', [['areaKey', 'riverside']], 40);
assert.ok(directory.some((item) => item.document?.name.endsWith(`/${gated}`)));
await request(`${db}/communities/${gated}/members/${owner.uid}`, { token: applicant.token, status: 403 });
await request(`${db}/community_membership_requests/${gated}_${applicant.uid}`, {
  token: applicant.token, status: 404,
});
await commit(applicant, [member(gated, applicant, 'member')], 403);
await commit(applicant, [member(open, applicant, 'owner')], 403);
await commit(applicant, [member(open, applicant, 'member')]);
await commit(applicant, [joinRequest(gated, applicant)]);
await request(`${db}/community_membership_requests/${gated}_${applicant.uid}`, {
  token: neighbor.token, status: 403,
});
const queue = await query(owner, 'community_membership_requests', [
  ['communityId', gated], ['status', 'pending'],
], 50);
assert.equal(queue.filter((item) => item.document).length, 1);
await query(neighbor, 'community_membership_requests', [['communityId', gated], ['status', 'pending']], 50, 403);
await commit(applicant, [review(gated, applicant, applicant, 'approved'), member(gated, applicant, 'member')], 403);
await commit(owner, [review(gated, applicant, owner, 'approved')], 403);
await commit(owner, [review(gated, applicant, owner, 'approved'), member(gated, applicant, 'member')]);
await request(`${db}/communities/${gated}/members?pagesize=100`, { token: applicant.token });
const memberships = await query(applicant, 'members', [['uid', applicant.uid]], 60, 200, true);
assert.equal(memberships.filter((item) => item.document).length, 2);

await commit(applicant, [role(gated, applicant, 'admin')], 403);
await commit(owner, [role(gated, owner, 'member')], 403);
await commit(owner, [role(gated, applicant, 'admin')]);
await commit(applicant, [role(gated, owner, 'admin')], 403);
await commit(neighbor, [joinRequest(gated, neighbor)]);
await commit(applicant, [review(gated, neighbor, applicant, 'rejected')]);
await request(`${db}/communities/${gated}/members/${neighbor.uid}`, { token: neighbor.token, status: 404 });
await commit(owner, [role(gated, applicant, 'member')]);
console.log('Phase 2 emulators passed: discovery, open joins, approval, rejection, private member lists, and role escalation guards.');
