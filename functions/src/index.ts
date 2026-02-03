import * as admin from 'firebase-admin';

admin.initializeApp();

export { onAttendanceWrite } from './attendance';
export { validateGroupMembership } from './groupMembership';
export { mergeSessionNotes } from './sessionNotes';
export {
  auditMembers,
  auditGroups,
  auditCoaches,
  auditGroupMemberships,
  auditTrainingSessions
} from './auditLog';
export { syncCoachActiveStatus, beforeSignIn } from './coachAuth';
