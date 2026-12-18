import assert from 'node:assert/strict';

import { account, commit, community, db, id, member, query, request, text, write } from './firestore_emulator_fixture.mjs';

const owner = await account('Resources Owner');
const neighbor = await account('Resources Neighbor');
const outsider = await account('Outside Resources');
const cid = id();
const help = id();
const item = id();
const service = id();
const lost = id();
const due = { timestampValue: new Date(Date.now() + 86400000 * 5).toISOString() };
const newDue = { timestampValue: new Date(Date.now() + 86400000 * 8).toISOString() };
const none = { nullValue: null };

const listed = (kind, rid, title, category) => write(`${kind}/${rid}`, {
  communityId: text(cid), authorId: text(owner.uid), author: text(owner.name),
  title: text(title), searchTitle: text(title.toLowerCase()), description: text('Details for our neighbors.'),
  category: text(category), status: text('open'), activeUid: none, due: none, photoPath: none,
}, ['createdAt']);

const response = (path, listingId, who, returnDate = none) => write(path, {
  listingId: text(listingId), ownerId: text(owner.uid), uid: text(who.uid),
  name: text(who.name), note: text('I can help with this.'), status: text('pending'), due: returnDate,
}, ['createdAt']);

const status = (path, value, activeUid = none, returnDate = none) => write(path, {
  status: text(value), activeUid, due: returnDate,
}, [], true);

const decision = (path, value) => write(path, { status: text(value) }, [], true);
const changeDue = (path, value) => write(path, { due: value }, [], true);

await commit(owner, [community(cid, owner, 'open'), member(cid, owner, 'owner')]);
await commit(neighbor, [member(cid, neighbor, 'member')]);

await commit(outsider, [listed('help_requests', help, 'Help carrying bags', 'Errands')], 403);
await commit(owner, [listed('help_requests', help, 'Help carrying bags', 'Unsafe category')], 403);
await commit(owner, [
  listed('help_requests', help, 'Help carrying bags', 'Errands'),
  listed('items', item, 'Borrow my drill', 'Tools'),
  listed('service_providers', service, 'Riverside Math Tutoring', 'Tutor'),
  listed('lost_found', lost, 'Lost gardening gloves', 'Lost'),
]);

const helpPath = `help_requests/${help}`;
const offerPath = `${helpPath}/offers/${neighbor.uid}`;
await request(`${db}/${helpPath}`, { token: outsider.token, status: 403 });
const foundHelp = await query(neighbor, 'help_requests', [['communityId', cid], ['category', 'Errands']], 50);
assert.equal(foundHelp.filter((result) => result.document).length, 1);

await commit(neighbor, [response(offerPath, help, neighbor)]);
await request(`${db}/${offerPath}`, { token: outsider.token, status: 403 });
await commit(neighbor, [decision(offerPath, 'accepted')], 403);
await commit(owner, [decision(offerPath, 'accepted')], 403);
await commit(owner, [decision(offerPath, 'accepted'), status(helpPath, 'matched', text(neighbor.uid))]);
await commit(owner, [status(helpPath, 'closed')], 403);
await commit(owner, [status(helpPath, 'closed'), decision(offerPath, 'completed')]);

const itemPath = `items/${item}`;
const borrow = `item_borrow_requests/${item}_${neighbor.uid}`;
await commit(neighbor, [response(borrow, item, neighbor)], 403);
await commit(neighbor, [response(borrow, item, neighbor, due)]);
const queue = await query(owner, 'item_borrow_requests', [['listingId', item]], 40);
assert.equal(queue.filter((entry) => entry.document).length, 1);
await query(neighbor, 'item_borrow_requests', [['listingId', item]], 40, 403);
await commit(owner, [decision(borrow, 'accepted'), status(itemPath, 'matched', text(neighbor.uid), due)]);
await commit(owner, [changeDue(itemPath, newDue)], 403);
await commit(owner, [changeDue(itemPath, newDue), changeDue(borrow, newDue)]);
await commit(owner, [status(itemPath, 'open'), decision(borrow, 'completed')]);
await commit(neighbor, [response(borrow, item, neighbor, due)]);
await commit(owner, [decision(borrow, 'declined')]);

await commit(neighbor, [write(`reports/item_${item}_${neighbor.uid}`, {
  targetType: text('item'), targetId: text(item), reporterId: text(neighbor.uid),
  reason: text('damaged'), status: text('pending'),
}, ['createdAt'])]);

const review = (actor, rating) => write(`service_providers/${service}/reviews/${actor.uid}`, {
  name: text(actor.name), text: text('Clear explanations.'), rating: { integerValue: String(rating) },
}, ['updatedAt']);
await commit(owner, [review(owner, 5)], 403);
await commit(neighbor, [review(neighbor, 8)], 403);
await commit(neighbor, [review(neighbor, 5)]);
await request(`${db}/service_providers/${service}/reviews?pagesize=50`, { token: neighbor.token });
await request(`${db}/service_providers/${service}/reviews?pagesize=50`, { token: outsider.token, status: 403 });

const lostFound = await query(neighbor, 'lost_found', [['communityId', cid], ['searchTitle', 'lost gardening gloves']], 50);
assert.equal(lostFound.filter((entry) => entry.document).length, 1);
await commit(neighbor, [status(`lost_found/${lost}`, 'closed')], 403);
await commit(owner, [status(`lost_found/${lost}`, 'closed')]);

console.log('Phase 4 emulators passed: help offers, lending and return dates, issue reports, reviews, lost-and-found search, recovery, and member isolation.');
