import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import * as admin from 'firebase-admin';
import { FieldValue } from 'firebase-admin/firestore';

const REGION = 'europe-west1';

export interface AuditEntry {
  collection: string;
  documentId: string;
  before: any;
  after: any;
  coachId: string | null;
  timestamp: FieldValue | Date;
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
  return onDocumentWritten(
    {
      document: `${collectionName}/{docId}`,
      region: REGION,
    },
    async (event) => {
      const db = admin.firestore();

      const before = event.data?.before.data();
      const after = event.data?.after.data();

      // Extract coachId from the document if available
      const coachId = after?.lwwCoachId || after?.coachId || before?.lwwCoachId || null;

      const entry: AuditEntry = {
        collection: collectionName,
        documentId: event.params.docId,
        before: before || null,
        after: after || null,
        coachId,
        timestamp: FieldValue.serverTimestamp(),
        operation: !before ? 'create' : !after ? 'delete' : 'update'
      };

      await db.collection('audit_logs').add(entry);

      return null;
    }
  );
}

// Export audit triggers for each collection
export const auditMembers = createAuditTrigger('members');
export const auditGroups = createAuditTrigger('groups');
export const auditCoaches = createAuditTrigger('coaches');
export const auditGroupMemberships = createAuditTrigger('groupMemberships');
export const auditTrainingSessions = createAuditTrigger('trainingSessions');
