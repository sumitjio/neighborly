const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

async function main() {
  const args = process.argv.slice(2);
  const read = (key) => args[args.indexOf(key) + 1];
  if (!args.includes('--project') || !args.includes('--uid')) {
    throw new Error('Provide --project <project-id> and --uid <firebase-auth-uid>.');
  }
  const projectId = read('--project');
  const uid = read('--uid');
  const emulator = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  if (!projectId || !uid || projectId.startsWith('--') || uid.startsWith('--')) {
    throw new Error('Project ID and UID are required.');
  }
  if (emulator && !projectId.startsWith('demo-')) {
    throw new Error('Use a demo project ID when the Auth emulator is selected.');
  }
  if (!emulator && (projectId.startsWith('demo-') || !args.includes('--live'))) {
    throw new Error('For a live change, use a real project ID and pass --live explicitly.');
  }
  initializeApp({ projectId });
  const auth = getAuth();
  const account = await auth.getUser(uid);
  const claims = { ...account.customClaims };
  if (args.includes('--revoke')) {
    delete claims.admin;
  } else {
    if (account.disabled || !account.emailVerified) {
      throw new Error('Use an active account with a verified email.');
    }
    claims.admin = true;
  }
  await auth.setCustomUserClaims(uid, claims);
  if (args.includes('--revoke')) await auth.revokeRefreshTokens(uid);
  console.log('Administrator claims updated. The account must refresh its Firebase session.');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
