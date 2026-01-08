import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export interface AuditEntry {
  collection: string;
  documentId: string;
  before: any;
  after: any;
  coachId: string | null;
  timestamp: admin.firestore.FieldValue | Date;
  operation: 'create' | 'update' | 'delete';
}

export function createAuditEntry(
  collection: string,
  documentId: string,
  before: any,
  after: any,
  coachId: string | null
): AuditEntry {
  let operation: 'create' | 'update' | 'delete';
  if (!before) {
    operation = 'create';
  } else if (!after) {
    operation = 'delete';
  } else {
    operation = 'update';
  }

  return {
    collection,
    documentId,
    before: before || null,
    after: after || null,
    coachId,
    timestamp: new Date(),
    operation
  };
}

// Generic audit logger factory
function createAuditTrigger(collectionName: string) {
  return functions.firestore
    .document(`${collectionName}/{docId}`)
    .onWrite(async (change, context) => {
      const db = admin.firestore();

      const before = change.before.data();
      const after = change.after.data();

      // Extract coachId from the document if available
      const coachId = after?.lwwCoachId || after?.coachId || before?.lwwCoachId || null;

      const entry: AuditEntry = {
        collection: collectionName,
        documentId: context.params.docId,
        before: before || null,
        after: after || null,
        coachId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        operation: !before ? 'create' : !after ? 'delete' : 'update'
      };

      await db.collection('audit_logs').add(entry);

      return null;
    });
}

// Export audit triggers for each collection
export const auditMembers = createAuditTrigger('members');
export const auditGroups = createAuditTrigger('groups');
export const auditCoaches = createAuditTrigger('coaches');
export const auditGroupMemberships = createAuditTrigger('groupMemberships');
export const auditTrainingSessions = createAuditTrigger('trainingSessions');
