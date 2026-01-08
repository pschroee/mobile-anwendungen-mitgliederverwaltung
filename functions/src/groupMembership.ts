import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import * as admin from 'firebase-admin';

const REGION = 'europe-west1';

export interface ORSetElement {
  value: string;
  addId: string;
  removed: boolean;
}

export function mergeORSet(local: ORSetElement[], remote: ORSetElement[]): ORSetElement[] {
  const merged = new Map<string, ORSetElement>();

  // Add all local elements
  for (const elem of local) {
    merged.set(elem.addId, elem);
  }

  // Merge remote elements
  for (const elem of remote) {
    const existing = merged.get(elem.addId);
    if (existing) {
      // Add wins: if either is NOT removed, keep it active
      const isRemoved = existing.removed && elem.removed;
      merged.set(elem.addId, {
        value: elem.value,
        addId: elem.addId,
        removed: isRemoved
      });
    } else {
      merged.set(elem.addId, elem);
    }
  }

  return Array.from(merged.values());
}

export const validateGroupMembership = onDocumentWritten(
  {
    document: 'groupMemberships/{membershipId}',
    region: REGION,
  },
  async (event) => {
    const after = event.data?.after.data();

    if (!after) {
      return null; // Deleted
    }

    const db = admin.firestore();

    // Validate member exists
    const memberDoc = await db.collection('members').doc(after.memberId).get();
    if (!memberDoc.exists) {
      console.error(`Member ${after.memberId} not found`);
      return null;
    }

    // Validate group exists
    const groupDoc = await db.collection('groups').doc(after.groupId).get();
    if (!groupDoc.exists) {
      console.error(`Group ${after.groupId} not found`);
      return null;
    }

    // Check for duplicate active memberships
    if (!after.orsetRemoved) {
      const duplicates = await db.collection('groupMemberships')
        .where('memberId', '==', after.memberId)
        .where('groupId', '==', after.groupId)
        .where('orsetRemoved', '==', false)
        .get();

      if (duplicates.size > 1) {
        // Keep only the one with the earliest startDate
        const docs = duplicates.docs.sort((a, b) => {
          const aData = a.data();
          const bData = b.data();
          return aData.startDate.toMillis() - bData.startDate.toMillis();
        });

        // Mark all but the first as removed
        const batch = db.batch();
        for (let i = 1; i < docs.length; i++) {
          batch.update(docs[i].ref, { orsetRemoved: true });
        }
        await batch.commit();
      }
    }

    return null;
  }
);
