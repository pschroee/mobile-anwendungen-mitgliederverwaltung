import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import * as admin from 'firebase-admin';

const REGION = 'europe-west1';

interface LWWValue {
  status: string;
  timestamp: Date;
  coachId: string;
  deviceId: string;
}

interface AttendanceData {
  lwwCoachId: string;
  lwwTimestamp: admin.firestore.Timestamp;
  lwwDeviceId: string;
  status: string;
  history: Array<{
    id: string;
    status: string;
    coachId: string;
    deviceId: string;
    timestamp: admin.firestore.Timestamp;
  }>;
}

export function mergeLWW(local: LWWValue, remote: LWWValue): LWWValue {
  const localTime = local.timestamp.getTime();
  const remoteTime = remote.timestamp.getTime();

  if (localTime > remoteTime) {
    return local;
  } else if (remoteTime > localTime) {
    return remote;
  } else {
    // Tie-breaker: lexicographic deviceId comparison
    return local.deviceId > remote.deviceId ? local : remote;
  }
}

export function detectConflict(
  before: { lwwCoachId: string; lwwTimestamp: Date },
  after: { lwwCoachId: string; lwwTimestamp: Date }
): boolean {
  // Different coach
  if (before.lwwCoachId === after.lwwCoachId) {
    return false;
  }

  // Within 5 minutes
  const timeDiff = Math.abs(
    after.lwwTimestamp.getTime() - before.lwwTimestamp.getTime()
  );
  const fiveMinutes = 5 * 60 * 1000;

  return timeDiff < fiveMinutes;
}

export const onAttendanceWrite = onDocumentWritten(
  {
    document: 'attendances/{attendanceId}',
    region: REGION,
  },
  async (event) => {
    const before = event.data?.before.data() as AttendanceData | undefined;
    const after = event.data?.after.data() as AttendanceData | undefined;

    if (!after) {
      // Document was deleted
      return null;
    }

    if (!before) {
      // Document was created - no conflict possible
      return null;
    }

    // Check for conflict
    const isConflict = detectConflict(
      {
        lwwCoachId: before.lwwCoachId,
        lwwTimestamp: before.lwwTimestamp.toDate()
      },
      {
        lwwCoachId: after.lwwCoachId,
        lwwTimestamp: after.lwwTimestamp.toDate()
      }
    );

    if (isConflict) {
      // Log conflict to audit_logs
      const db = admin.firestore();
      await db.collection('audit_logs').add({
        type: 'attendance_conflict',
        documentId: event.params.attendanceId,
        before: {
          status: before.status,
          coachId: before.lwwCoachId,
          timestamp: before.lwwTimestamp
        },
        after: {
          status: after.status,
          coachId: after.lwwCoachId,
          timestamp: after.lwwTimestamp
        },
        detectedAt: admin.firestore.FieldValue.serverTimestamp()
      });
    }

    return null;
  }
);
