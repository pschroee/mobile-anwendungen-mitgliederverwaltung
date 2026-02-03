import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import { beforeUserSignedIn } from 'firebase-functions/v2/identity';
import * as admin from 'firebase-admin';

const REGION = 'europe-west1';

interface CoachData {
  isActive?: boolean;
}

/**
 * Cloud Function that syncs coach.isActive status to Firebase Auth.
 * When a coach is deactivated (isActive = false), the Firebase Auth user is disabled.
 * When a coach is reactivated (isActive = true), the Firebase Auth user is enabled.
 */
export const syncCoachActiveStatus = onDocumentWritten(
  {
    document: 'coaches/{coachId}',
    region: REGION,
  },
  async (event) => {
    const coachId = event.params.coachId;

    // Document was deleted
    if (!event.data?.after.exists) {
      console.log(`Coach ${coachId} was deleted, skipping auth sync`);
      return null;
    }

    const beforeData = event.data?.before.exists
      ? (event.data.before.data() as CoachData)
      : null;
    const afterData = event.data?.after.data() as CoachData;

    if (!afterData) {
      console.log(`No data for coach ${coachId}`);
      return null;
    }

    const wasActive = beforeData?.isActive ?? true;
    const isActive = afterData.isActive ?? true;

    // Only update if isActive status changed
    if (wasActive === isActive) {
      return null;
    }

    try {
      // Update Firebase Auth user disabled status (disabled = !isActive)
      await admin.auth().updateUser(coachId, {
        disabled: !isActive,
      });

      console.log(
        `Coach ${coachId} auth status updated: disabled=${!isActive}`
      );
      return null;
    } catch (error) {
      // User might not exist in Auth yet (e.g., coach created without login)
      console.error(
        `Failed to update auth status for coach ${coachId}:`,
        error
      );
      return null;
    }
  }
);

/**
 * Blocking function that runs before each sign-in.
 * Syncs Firebase Auth disabled status back to Firestore isActive.
 * If the user was re-enabled in Firebase Auth, this updates Firestore accordingly.
 */
export const beforeSignIn = beforeUserSignedIn(
  async (event) => {
    const user = event.data;
    if (!user) {
      return;
    }

    const uid = user.uid;
    const db = admin.firestore();

    try {
      const coachDoc = await db.collection('coaches').doc(uid).get();

      if (!coachDoc.exists) {
        // No coach document yet, will be created after login
        return;
      }

      const coachData = coachDoc.data() as CoachData;
      const firestoreIsActive = coachData?.isActive ?? true;

      // If Firebase Auth user is enabled but Firestore shows inactive,
      // sync Firestore to match Firebase Auth (user was re-enabled via backend)
      if (!user.disabled && !firestoreIsActive) {
        await db.collection('coaches').doc(uid).update({
          isActive: true,
        });
        console.log(`Coach ${uid} reactivated via Firebase Auth, synced to Firestore`);
      }
    } catch (error) {
      console.error(`Error in beforeSignIn for ${uid}:`, error);
      // Don't block sign-in on error
    }
  }
);
