export enum UserRole {
  STUDENT = 'student',
  DOCTOR = 'doctor',
}

export enum UserApprovalStatus {
  PENDING = 'pending',
  APPROVED = 'approved',
  REJECTED = 'rejected',
}

export enum ProjectStatus {
  AVAILABLE = 'available',
  LOCKED = 'locked',
  COMPLETED = 'completed',
  RECRUITING = 'recruiting',
  PENDING_SUPERVISOR = 'pending_supervisor',
  APPROVED = 'approved',
  REJECTED = 'rejected',
}

export enum RequestStatus {
  PENDING = 'pending',
  APPROVED = 'approved',
  REJECTED = 'rejected',
}

export enum InvitationStatus {
  PENDING = 'pending',
  ACCEPTED = 'accepted',
  REJECTED = 'rejected',
}

export enum NotificationType {
  APPROVAL = 'approval',
  REJECTION = 'rejection',
  FEEDBACK = 'feedback',
  INFO = 'info',
  INVITATION = 'invitation',
  SUPERVISOR_REQUEST = 'supervisor_request',
  TEAM_FULL = 'team_full',
}
