import { onDocumentUpdated } from 'firebase-functions/v2/firestore';

const REGION = 'europe-west1';

export interface SessionNote {
  id: string;
  text: string;
  coachId: string;
  timestamp: Date;
}

export function mergeNotes(local: SessionNote[], remote: SessionNote[]): SessionNote[] {
  const merged = new Map<string, SessionNote>();

  for (const note of local) {
    merged.set(note.id, note);
  }

  for (const note of remote) {
    if (!merged.has(note.id)) {
      merged.set(note.id, note);
    }
  }

  return Array.from(merged.values());
}

export const mergeSessionNotes = onDocumentUpdated(
  {
    document: 'trainingSessions/{sessionId}',
    region: REGION,
  },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after) {
      return null;
    }

    const beforeNotes: SessionNote[] = before.notes || [];
    const afterNotes: SessionNote[] = after.notes || [];

    // Check if notes were modified
    if (JSON.stringify(beforeNotes) === JSON.stringify(afterNotes)) {
      return null;
    }

    // Merge using G-Set logic (union by id)
    const mergedNotes = mergeNotes(beforeNotes, afterNotes);

    // Only update if merge produced different result
    if (mergedNotes.length !== afterNotes.length) {
      await event.data?.after.ref.update({ notes: mergedNotes });
    }

    return null;
  }
);
