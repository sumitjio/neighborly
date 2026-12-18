import { createHash } from 'node:crypto';
import { createRequire } from 'node:module';

// This fixture always connects to local emulators, even on a machine that has
// production Firebase credentials or a different default project configured.
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
const require = createRequire(new URL('../functions/package.json', import.meta.url));
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const app = initializeApp({ projectId: 'demo-neighborly' });
const auth = getAuth(app);
const db = getFirestore(app);

const password = 'neighborly-demo-only';
const people = [
  { uid: 'demo_maya', email: 'maya@example.test', displayName: 'Maya Patel', bio: 'Garden enthusiast and neighborhood volunteer.' },
  { uid: 'demo_arjun', email: 'arjun@example.test', displayName: 'Arjun Mehta', bio: 'Happy to lend tools and share practical skills.' },
  { uid: 'demo_leena', email: 'leena@example.test', displayName: 'Leena Rao', bio: 'Teacher, reader and weekend cyclist.' },
  { uid: 'demo_admin', email: 'admin@example.test', displayName: 'Demo Administrator', bio: '' },
  { uid: 'demo_nikhil', email: 'nikhil@example.test', displayName: 'Nikhil Shah', bio: 'Recently moved to the area.' },
];

const [maya, arjun, leena, administrator, nikhil] = people;
for (const person of people) {
  try {
    await auth.getUser(person.uid);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
    const { bio, ...user } = person;
    await auth.createUser({ ...user, emailVerified: true, password });
  }
}
await auth.setCustomUserClaims(administrator.uid, { admin: true });

const id = (name) => createHash('sha256').update(`neighborly-demo:${name}`).digest('hex').slice(0, 20);
const ago = (minutes) => Timestamp.fromMillis(Date.now() - minutes * 60_000);
const communityId = id('riverside');
const gardenId = id('garden');
const marker = db.doc('demo_metadata/portfolio_v1');

const seeded = await db.runTransaction(async (tx) => {
  if ((await tx.get(marker)).exists) return false;
  const put = (path, data) => tx.create(db.doc(path), data);
  for (const user of people) {
    put(`users/${user.uid}`, {
      displayName: user.displayName, bio: user.bio, avatarPath: null,
      createdAt: ago(2880), updatedAt: ago(2880),
    });
  }

  put(`communities/${communityId}`, {
    name: 'Riverside Neighbors', area: 'Riverside', areaKey: 'riverside',
    description: 'A friendly corner of the city for sharing ideas, small favors and local news.',
    ownerId: maya.uid, access: 'open', createdAt: ago(2880),
  });
  put(`communities/${gardenId}`, {
    name: 'Riverside Garden Club', area: 'Riverside', areaKey: 'riverside',
    description: 'Grow together, swap plants and organize weekend garden projects.',
    ownerId: leena.uid, access: 'approval', createdAt: ago(1440),
  });
  for (const [user, role] of [[maya, 'owner'], [arjun, 'member'], [leena, 'member']]) {
    put(`communities/${communityId}/members/${user.uid}`, {
      uid: user.uid, communityId, displayName: user.displayName, role, joinedAt: ago(1440),
    });
  }
  put(`communities/${gardenId}/members/${leena.uid}`, {
    uid: leena.uid, communityId: gardenId, displayName: leena.displayName, role: 'owner', joinedAt: ago(1440),
  });
  put(`community_membership_requests/${gardenId}_${nikhil.uid}`, {
    uid: nikhil.uid, communityId: gardenId, displayName: nikhil.displayName,
    status: 'pending', submittedAt: ago(90),
  });

  const posts = [
    ['cleanup', arjun, 'announcement', 'Saturday is our neighborhood clean-up! Meet at the community park at 9 AM. Bring gloves and a water bottle if you can.', 25],
    ['plants', leena, 'update', 'My balcony herbs are thriving. I have extra basil seedlings to share with anyone nearby!', 65],
    ['books', maya, 'question', 'Would anyone be interested in a little free library near the park? I can help set up a book exchange.', 180],
    ['cafe', arjun, 'recommendation', 'The new corner bakery has wonderful fresh bread. A lovely spot for a weekend catch-up.', 320],
  ];
  for (const [key, author, category, text, minutes] of posts) {
    put(`posts/${id(key)}`, {
      communityId, authorId: author.uid, author: author.displayName,
      category, text, likes: key === 'cleanup' ? 1 : 0, imagePath: null, createdAt: ago(minutes),
    });
  }
  put(`posts/${id('cleanup')}/likes/${maya.uid}`, { createdAt: ago(15) });
  put(`posts/${id('cleanup')}/comments/${id('cleanup-comment')}`, {
    authorId: leena.uid, author: leena.displayName, text: 'Count me in! I can bring extra gloves.',
    parentId: null, createdAt: ago(10),
  });

  const listings = [
    ['help_requests', 'groceries', leena, 'Help picking up groceries', 'Errands', 'Could someone collect a small grocery order on their way home this evening?'],
    ['items', 'drill', arjun, 'Cordless drill set', 'Tools', 'Available for weekend home projects. Includes drill bits and charger.'],
    ['service_providers', 'math', leena, 'Math tutoring for students', 'Tutor', 'Friendly, patient tutoring for middle and high school students.'],
    ['lost_found', 'keys', arjun, 'Found keys near Riverside Park', 'Found', 'A small keyring was found by the park entrance. Message me with a description.'],
  ];
  for (const [kind, key, author, title, category, description] of listings) {
    put(`${kind}/${id(key)}`, {
      communityId, authorId: author.uid, author: author.displayName,
      title, searchTitle: title.toLowerCase(), description, category,
      status: 'open', activeUid: null, due: null, photoPath: null, createdAt: ago(50),
    });
  }
  put(`service_providers/${id('math')}/reviews/${arjun.uid}`, {
    name: arjun.displayName, text: 'Very clear explanations and a great experience.', rating: 5, updatedAt: ago(30),
  });

  const participants = [maya.uid, arjun.uid].sort();
  const chatId = participants.join('_');
  const messages = [
    [maya, 'Hi Arjun! Is the drill still available this weekend?', 26],
    [arjun, 'Absolutely! I can drop it off Saturday morning before the clean-up.', 12],
  ];
  const lastMessageId = id('message-1');
  put(`chats/${chatId}`, {
    communityId, participants, names: { [maya.uid]: maya.displayName, [arjun.uid]: arjun.displayName },
    unread: { [maya.uid]: 1, [arjun.uid]: 0 }, readAt: { [maya.uid]: ago(26), [arjun.uid]: ago(12) },
    preview: messages[1][1], updatedAt: ago(12), lastMessageId, lastSender: arjun.uid,
  });
  for (const [index, [sender, text, minutes]] of messages.entries()) {
    put(`chats/${chatId}/messages/${id(`message-${index}`)}`, {
      senderId: sender.uid, text, imagePath: null, createdAt: ago(minutes),
    });
  }
  put(`notifications/${id('welcome')}`, {
    recipientId: maya.uid, kind: 'announcement', title: 'Neighborhood clean-up',
    body: 'Join your neighbors at Riverside Park on Saturday.', route: `/posts/${id('cleanup')}`,
    createdAt: ago(25), readAt: null,
  });
  // An intentionally reviewable report gives the admin dashboard a real queue item.
  const reportId = `post_${id('cafe')}_${maya.uid}`;
  put(`reports/${reportId}`, {
    targetType: 'post', targetId: id('cafe'), reporterId: maya.uid,
    reason: 'spam', status: 'pending', createdAt: ago(15),
  });
  put(marker.path, { seededAt: ago(0) });
  return true;
});

console.log(seeded ? 'Neighborly demo data created.' : 'Neighborly demo already exists. Your changes are preserved.');
console.log('Member: maya@example.test | Admin: admin@example.test');
console.log(`Local emulator password: ${password}`);
await db.terminate();
await deleteApp(app);
