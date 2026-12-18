import assert from 'node:assert/strict';

import { account, commit, community, db, id, member, query, request, text, write } from './firestore_emulator_fixture.mjs';

const first = await account('Chat First');
const second = await account('Chat Second');
const outsider = await account('Unrelated User');
const communityId = id();
const [small, large] = [first.uid, second.uid].sort();
const chatId = `${small}_${large}`;
const chat = `chats/${chatId}`;
const base = 'projects/demo-neighborly/databases/(default)/documents';
const none = { nullValue: null };
const int = (value) => ({ integerValue: String(value) });
const map = (fields) => ({ mapValue: { fields } });
const list = (values) => ({ arrayValue: { values } });

await commit(first, [community(communityId, first, 'open'), member(communityId, first, 'owner')]);
await commit(second, [member(communityId, second, 'member')]);

const fields = {
  communityId: text(communityId),
  participants: list([text(small), text(large)]),
  names: map({ [first.uid]: text(first.name), [second.uid]: text(second.name) }),
  unread: map({ [first.uid]: int(0), [second.uid]: int(0) }),
  readAt: map({ [first.uid]: none, [second.uid]: none }),
  preview: text(''), lastMessageId: none, lastSender: none,
};
await request(`${db}/${chat}`, { token: first.token, status: 404 });
await request(`${db}/${chat}`, { token: outsider.token, status: 403 });
await commit(outsider, [write(chat, fields, ['updatedAt'])], 403);
const privacy = (allowed) => write(`users/${second.uid}/settings/privacy`, {
  allowNewChats: { booleanValue: allowed },
}, ['updatedAt']);
await commit(first, [privacy(false)], 403);
await commit(second, [privacy(false)]);
await commit(first, [write(chat, fields, ['updatedAt'])], 403);
await commit(second, [privacy(true)]);
await commit(first, [write(chat, fields, ['updatedAt'])]);
await request(`${db}/${chat}`, { token: outsider.token, status: 403 });
await request(`${db}/${chat}`, { token: second.token });

function transmission(sender, firstUnread, secondUnread, messageId = id()) {
  return [
    write(`${chat}/messages/${messageId}`, {
      senderId: text(sender.uid), text: text('Are you free Saturday?'), imagePath: none,
    }, ['createdAt']),
    write(chat, {
      unread: map({ [first.uid]: int(firstUnread), [second.uid]: int(secondUnread) }),
      preview: text('Are you free Saturday?'), lastMessageId: text(messageId), lastSender: text(sender.uid),
    }, ['updatedAt'], true),
  ];
}

const messageId = id();
await commit(first, [transmission(first, 0, 1)[0]], 403);
await commit(first, transmission(first, 0, 20), 403);
await commit(first, transmission(first, 0, 1, messageId));
await request(`${db}/${chat}/messages/${messageId}`, { token: outsider.token, status: 403 });
await request(`${db}/${chat}/messages/${messageId}`, { token: second.token });

if (process.env.CHECK_FUNCTIONS === '1') {
  const filters = [['recipientId', second.uid], ['kind', 'message']];
  let events = [];
  const deadline = Date.now() + 90000;
  while (Date.now() < deadline) {
    events = (await query(second, 'notifications', filters, 60))
      .filter((entry) => entry.document?.fields.route.stringValue === `/messages/chat/${chatId}`);
    if (events.length) break;
    await new Promise((resolve) => setTimeout(resolve, 1000));
  }
  assert.equal(events.length, 1, 'Expected one chat trigger notification');
  console.log('Functions emulator delivered one in-app alert to the chat recipient.');
}

const read = {
  update: { name: `${base}/${chat}`, fields: { unread: map({ [second.uid]: int(0) }) } },
  updateMask: { fieldPaths: [`unread.${second.uid}`] },
  updateTransforms: [{ fieldPath: `readAt.${second.uid}`, setToServerValue: 'REQUEST_TIME' }],
};
await commit(first, [read], 403);
await commit(second, [read]);
const state = await request(`${db}/${chat}`, { token: first.token });
assert.equal(state.fields.unread.mapValue.fields[second.uid].integerValue, '0');
assert.ok(state.fields.readAt.mapValue.fields[second.uid].timestampValue);

const block = `users/${second.uid}/blocked/${first.uid}`;
await commit(second, [write(block, { name: text(first.name) }, ['createdAt'])]);
await commit(first, transmission(first, 0, 1), 403);
await commit(second, transmission(second, 1, 0), 403);
await commit(first, [{ delete: `${base}/${block}` }], 403);
await commit(second, [{ delete: `${base}/${block}` }]);
await commit(second, transmission(second, 1, 0));

await commit(first, [write(`reports/chat_${chatId}_${first.uid}`, {
  targetType: text('chat'), targetId: text(chatId), reporterId: text(first.uid), reason: text('spam'), status: text('pending'),
}, ['createdAt'])]);

const notification = `notifications/${id()}`;
const notificationWrite = write(notification, {
  recipientId: text(second.uid), kind: text('message'), title: text('New message'),
  body: text('A neighbor sent a private message.'), route: text(`/messages/chat/${chatId}`), readAt: none,
}, ['createdAt']);
await commit(first, [notificationWrite], 403);
await commit({ token: 'owner' }, [notificationWrite]);
await request(`${db}/${notification}`, { token: first.token, status: 403 });
await request(`${db}/${notification}`, { token: second.token });
await commit(second, [write(notification, { title: text('Fake notice') }, [], true)], 403);
await commit(second, [write(notification, {}, ['readAt'], true)]);

console.log('Phase 5 emulators passed: participant isolation, atomic unread counts, read receipts, block enforcement, reports, and private notifications.');
