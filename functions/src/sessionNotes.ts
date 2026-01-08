import * as functions from 'firebase-functions';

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

export const mergeSessionNotes = functions.firestore
  .document('trainingSessions/{sessionId}')
  .onUpdate(async (change) => {
    const before = change.before.data();
    const after = change.after.data();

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
      await change.after.ref.update({ notes: mergedNotes });
    }

    return null;
  });
