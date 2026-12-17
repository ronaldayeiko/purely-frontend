import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

async function main(): Promise<void> {
  const uid = process.env.FIREBASE_ADMIN_UID;
  if (!uid) throw new Error('Set FIREBASE_ADMIN_UID to the target Firebase Auth UID.');
  if (getApps().length === 0) initializeApp();

  const auth = getAuth();
  const user = await auth.getUser(uid);
  await auth.setCustomUserClaims(uid, { ...user.customClaims, admin: true });
  console.log(`Granted admin claim to ${uid}. Ask the user to sign out and back in.`);
}

main().catch((error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});
