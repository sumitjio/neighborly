const assert = require('node:assert/strict');
const { test } = require('node:test');
const { notificationId } = require('../lib/notifications.js');

test('notification IDs are stable per event and recipient', () => {
  assert.equal(notificationId('firestore-event', 'neighbor'), notificationId('firestore-event', 'neighbor'));
  assert.notEqual(notificationId('firestore-event', 'neighbor'), notificationId('firestore-event', 'other'));
  assert.notEqual(notificationId('event', 'a'), notificationId('event2', 'a'));
  assert.match(notificationId('event', 'a'), /^[a-f0-9]{64}$/);
});
