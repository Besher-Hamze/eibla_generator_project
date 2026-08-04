import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { Invitation, InvitationDocument } from './schemas/invitation.schema';
import { Project, ProjectDocument } from '../projects/schemas/project.schema';
import { User, UserDocument } from '../users/schemas/user.schema';
import {
  CreateStudentProjectDto,
  SendInvitationsDto,
  SubmitSupervisorDto,
  UpdateStudentProjectDto,
} from './dto/invitation.dto';
import { NotificationsService } from '../notifications/notifications.service';
import {
  InvitationStatus,
  NotificationType,
  ProjectStatus,
  UserRole,
} from '../common/enums';

@Injectable()
export class InvitationsService {
  private readonly activeTeamStatuses = [
    ProjectStatus.RECRUITING,
    ProjectStatus.PENDING_SUPERVISOR,
    ProjectStatus.APPROVED,
  ];

  constructor(
    @InjectModel(Invitation.name)
    private invitationModel: Model<InvitationDocument>,
    @InjectModel(Project.name) private projectModel: Model<ProjectDocument>,
    @InjectModel(User.name) private userModel: Model<UserDocument>,
    private notificationsService: NotificationsService,
  ) {}

  async createStudentProject(studentId: string, dto: CreateStudentProjectDto) {
    const ownerId = new Types.ObjectId(studentId);

    const membership = await this.findActiveMembership(studentId);
    if (membership) {
      if (String(membership.ownerId) === studentId) {
        throw new ConflictException(
          'لديك مشروع بالفعل. يمكنك تعديله من صفحة مشروعي.',
        );
      }
      throw new ConflictException(
        'أنت عضو في مشروع فريق. لا يمكنك إنشاء مشروع جديد.',
      );
    }

    return this.projectModel.create({
      title: dto.title,
      description: dto.description,
      technologies: dto.technologies ?? [],
      maxStudents: dto.maxStudents,
      enrolledCount: 1,
      status: ProjectStatus.RECRUITING,
      ownerId,
      createdBy: ownerId,
      memberIds: [ownerId],
    }).then((p) =>
      p.populate([
        { path: 'memberIds', select: 'name email studentId' },
        { path: 'ownerId', select: 'name email studentId' },
      ]),
    );
  }

  async updateStudentProject(
    projectId: string,
    ownerId: string,
    dto: UpdateStudentProjectDto,
  ) {
    const project = await this.assertOwner(projectId, ownerId);

    if (
      project.status !== ProjectStatus.RECRUITING &&
      project.status !== ProjectStatus.REJECTED
    ) {
      throw new BadRequestException(
        'لا يمكن التعديل بعد إرسال الطلب للمشرف أو الموافقة عليه',
      );
    }

    if (dto.maxStudents != null && dto.maxStudents < project.enrolledCount) {
      throw new BadRequestException(
        `عدد الطلاب لا يمكن أن يكون أقل من ${project.enrolledCount} (الأعضاء الحاليين)`,
      );
    }

    if (dto.title != null) project.title = dto.title;
    if (dto.description != null) project.description = dto.description;
    if (dto.technologies != null) project.technologies = dto.technologies;
    if (dto.maxStudents != null) project.maxStudents = dto.maxStudents;

    if (project.status === ProjectStatus.REJECTED) {
      project.status = ProjectStatus.RECRUITING;
      project.supervisorId = null;
    }

    await project.save();
    return project.populate(['supervisorId', 'memberIds', 'ownerId']);
  }

  findMyProjects(studentId: string) {
    const oid = new Types.ObjectId(studentId);
    return this.projectModel
      .find({ ownerId: oid })
      .populate('supervisorId', 'name email department')
      .populate('memberIds', 'name email studentId')
      .sort({ createdAt: -1 })
      .exec();
  }

  async findMyProject(studentId: string) {
    const oid = new Types.ObjectId(studentId);
    return this.projectModel
      .findOne({
        ownerId: oid,
        status: {
          $in: [
            ProjectStatus.RECRUITING,
            ProjectStatus.PENDING_SUPERVISOR,
            ProjectStatus.APPROVED,
            ProjectStatus.REJECTED,
          ],
        },
      })
      .populate('supervisorId', 'name email department')
      .populate('memberIds', 'name email studentId')
      .sort({ createdAt: -1 })
      .exec();
  }

  findJoinedProjects(studentId: string) {
    const oid = new Types.ObjectId(studentId);
    return this.projectModel
      .find({
        memberIds: oid,
        ownerId: { $ne: oid },
      })
      .populate('ownerId', 'name email studentId')
      .populate('supervisorId', 'name email department')
      .populate('memberIds', 'name email studentId')
      .sort({ createdAt: -1 })
      .exec();
  }

  async getProjectDetail(projectId: string, userId: string) {
    const project = await this.projectModel
      .findById(projectId)
      .populate('ownerId', 'name email studentId')
      .populate('supervisorId', 'name email department')
      .populate('memberIds', 'name email studentId')
      .exec();
    if (!project) throw new NotFoundException('المشروع غير موجود');

    await this.hydrateMemberIds(project);

    if (project.enrolledCount !== project.memberIds.length) {
      project.enrolledCount = project.memberIds.length;
      await project.save();
    }

    const isMember = project.memberIds.some(
      (m) => this.refId(m) === userId,
    );
    const isOwner = this.refId(project.ownerId) === userId;
    const isSupervisor = this.refId(project.supervisorId) === userId;

    const pendingInvite = await this.invitationModel.findOne({
      projectId: new Types.ObjectId(projectId),
      toUserId: new Types.ObjectId(userId),
      status: InvitationStatus.PENDING,
    });

    if (!isMember && !isOwner && !isSupervisor && !pendingInvite) {
      throw new ForbiddenException('غير مصرح');
    }

    const invitations = await this.invitationModel
      .find({ projectId: new Types.ObjectId(projectId) })
      .populate('toUserId', 'name email studentId')
      .exec();

    const canSeeInvitations = isOwner || isMember;
    return {
      project,
      invitations: canSeeInvitations ? invitations : [],
    };
  }

  async sendInvitations(
    projectId: string,
    ownerId: string,
    dto: SendInvitationsDto,
  ) {
    const project = await this.assertOwner(projectId, ownerId);

    if (project.status !== ProjectStatus.RECRUITING) {
      throw new BadRequestException('المشروع ليس في مرحلة التجنيد');
    }

    const currentMembers = project.memberIds.length;
    const slotsLeft = project.maxStudents - currentMembers;
    if (slotsLeft <= 0) {
      throw new BadRequestException('اكتمل عدد أعضاء الفريق');
    }

    if (dto.studentIds.length > slotsLeft) {
      throw new BadRequestException(`يمكنك دعوة ${slotsLeft} طالب فقط`);
    }

    const owner = await this.userModel.findById(ownerId);
    const created: InvitationDocument[] = [];

    for (const sid of dto.studentIds) {
      if (sid === ownerId) continue;

      const student = await this.userModel.findById(sid);
      if (!student || student.role !== UserRole.STUDENT) continue;

      const studentTeam = await this.findActiveMembership(sid);
      if (studentTeam) continue;

      const alreadyMember = project.memberIds.some((m) => this.refId(m) === sid);
      if (alreadyMember) continue;

      const existingInv = await this.invitationModel.findOne({
        projectId: new Types.ObjectId(projectId),
        toUserId: new Types.ObjectId(sid),
      });

      if (existingInv?.status === InvitationStatus.PENDING) continue;
      if (existingInv?.status === InvitationStatus.ACCEPTED) continue;

      if (existingInv?.status === InvitationStatus.REJECTED) {
        existingInv.status = InvitationStatus.PENDING;
        existingInv.message = dto.message ?? '';
        existingInv.fromUserId = new Types.ObjectId(ownerId);
        await existingInv.save();
        created.push(existingInv);

        await this.notificationsService.create({
          userId: sid,
          type: NotificationType.INVITATION,
          title: 'دعوة للانضمام لمشروع',
          message: `${owner?.name} يدعوك للانضمام لمشروع "${project.title}"`,
        });
        continue;
      }

      const inv = await this.invitationModel.create({
        projectId: new Types.ObjectId(projectId),
        fromUserId: new Types.ObjectId(ownerId),
        toUserId: new Types.ObjectId(sid),
        message: dto.message ?? '',
      });
      created.push(inv);

      await this.notificationsService.create({
        userId: sid,
        type: NotificationType.INVITATION,
        title: 'دعوة للانضمام لمشروع',
        message: `${owner?.name} يدعوك للانضمام لمشروع "${project.title}"`,
      });
    }

    if (created.length === 0) {
      throw new BadRequestException(
        'لم يتم إرسال أي دعوة. قد يكون الطلاب أعضاء بالفعل أو لديهم دعوة قيد الانتظار.',
      );
    }

    return { sent: created.length, invitations: created };
  }

  async findReceivedInvitations(studentId: string) {
    const membership = await this.findActiveMembership(studentId);
    if (membership && String(membership.ownerId) !== studentId) {
      return [];
    }

    const oid = new Types.ObjectId(studentId);
    return this.invitationModel
      .find({ toUserId: oid, status: InvitationStatus.PENDING })
      .populate('projectId')
      .populate('fromUserId', 'name email studentId')
      .sort({ createdAt: -1 })
      .exec();
  }

  async respondInvitation(
    invitationId: string,
    studentId: string,
    accept: boolean,
  ) {
    const inv = await this.invitationModel.findById(invitationId).exec();
    if (!inv) throw new NotFoundException('الدعوة غير موجودة');
    if (this.refId(inv.toUserId) !== studentId) {
      throw new ForbiddenException('غير مصرح');
    }
    if (inv.status !== InvitationStatus.PENDING) {
      throw new BadRequestException('تمت معالجة الدعوة مسبقاً');
    }

    const project = await this.projectModel.findById(inv.projectId).exec();
    if (!project) throw new NotFoundException('المشروع غير موجود');

    if (!accept) {
      inv.status = InvitationStatus.REJECTED;
      await inv.save();
      await this.notificationsService.create({
        userId: String(inv.fromUserId),
        type: NotificationType.REJECTION,
        title: 'رفض دعوة المشروع',
        message: `رفض طالب الدعوة لمشروع "${project.title}"`,
      });
      return inv;
    }

    if (project.status !== ProjectStatus.RECRUITING) {
      throw new BadRequestException('المشروع لم يعد يقبل أعضاء');
    }
    if (project.enrolledCount >= project.maxStudents) {
      throw new BadRequestException('اكتمل عدد أعضاء الفريق');
    }

    const otherTeam = await this.findActiveMembership(studentId, String(project._id));
    if (otherTeam) {
      throw new BadRequestException(
        'أنت منضم لمشروع فريق آخر. لا يمكنك قبول دعوة جديدة.',
      );
    }

    inv.status = InvitationStatus.ACCEPTED;
    await inv.save();

    project.memberIds.push(new Types.ObjectId(studentId));
    project.enrolledCount = project.memberIds.length;
    await project.save();

    await this.invitationModel.updateMany(
      {
        toUserId: new Types.ObjectId(studentId),
        status: InvitationStatus.PENDING,
        _id: { $ne: inv._id },
      },
      { $set: { status: InvitationStatus.REJECTED } },
    );

    await this.notificationsService.create({
      userId: String(inv.fromUserId),
      type: NotificationType.APPROVAL,
      title: 'قبول دعوة المشروع',
      message: `انضم طالب لمشروع "${project.title}" (${project.enrolledCount}/${project.maxStudents})`,
    });

    if (project.enrolledCount >= project.maxStudents) {
      await this.notificationsService.create({
        userId: String(project.ownerId),
        type: NotificationType.TEAM_FULL,
        title: 'اكتمل الفريق!',
        message: `اكتمل عدد أعضاء مشروع "${project.title}". يمكنك إرسال الطلب للمشرف.`,
      });
    }

    return inv.populate(['projectId', 'fromUserId']);
  }

  async submitToSupervisor(
    projectId: string,
    ownerId: string,
    dto: SubmitSupervisorDto,
  ) {
    const project = await this.assertOwner(projectId, ownerId);

    if (
      project.status !== ProjectStatus.RECRUITING &&
      project.status !== ProjectStatus.REJECTED
    ) {
      throw new BadRequestException('لا يمكن إرسال الطلب في هذه المرحلة');
    }

    const teamSize = project.memberIds.length;
    if (teamSize < project.maxStudents) {
      throw new BadRequestException(
        `الفريق غير مكتمل (${teamSize}/${project.maxStudents})`,
      );
    }

    const doctor = await this.userModel.findById(dto.doctorId);
    if (!doctor || doctor.role !== UserRole.DOCTOR) {
      throw new NotFoundException('الدكتور غير موجود');
    }

    project.supervisorId = new Types.ObjectId(dto.doctorId);
    project.status = ProjectStatus.PENDING_SUPERVISOR;
    project.enrolledCount = teamSize;
    await project.save();

    await this.notificationsService.create({
      userId: dto.doctorId,
      type: NotificationType.SUPERVISOR_REQUEST,
      title: 'طلب إشراف على مشروع',
      message: `مشروع "${project.title}" بفريق كامل (${project.enrolledCount} طلاب) يحتاج موافقتك`,
    });

    for (const memberId of project.memberIds) {
      if (String(memberId) === ownerId) continue;
      await this.notificationsService.create({
        userId: String(memberId),
        type: NotificationType.INFO,
        title: 'إرسال للمشرف',
        message: `تم إرسال مشروع "${project.title}" للدكتور ${doctor.name} للموافقة`,
      });
    }

    return project.populate(['supervisorId', 'memberIds', 'ownerId']);
  }

  findSupervisorPending(doctorId: string) {
    return this.projectModel
      .find({
        supervisorId: new Types.ObjectId(doctorId),
        status: ProjectStatus.PENDING_SUPERVISOR,
      })
      .populate('ownerId', 'name email studentId')
      .populate('memberIds', 'name email studentId')
      .sort({ updatedAt: -1 })
      .exec();
  }

  findSupervisorHandled(doctorId: string) {
    return this.projectModel
      .find({
        supervisorId: new Types.ObjectId(doctorId),
        status: { $in: [ProjectStatus.APPROVED, ProjectStatus.REJECTED] },
      })
      .populate('ownerId', 'name email studentId')
      .populate('memberIds', 'name email studentId')
      .sort({ updatedAt: -1 })
      .exec();
  }

  findAllSupervisorProjects(doctorId: string, status?: string) {
    const filter: Record<string, unknown> = {
      supervisorId: new Types.ObjectId(doctorId),
    };

    if (status && status !== 'all') {
      filter.status = status;
    } else {
      filter.status = {
        $in: [
          ProjectStatus.PENDING_SUPERVISOR,
          ProjectStatus.APPROVED,
          ProjectStatus.REJECTED,
        ],
      };
    }

    return this.projectModel
      .find(filter)
      .populate('ownerId', 'name email studentId')
      .populate('memberIds', 'name email studentId')
      .sort({ updatedAt: -1 })
      .exec();
  }

  async approveSupervisor(projectId: string, doctorId: string) {
    const project = await this.assertSupervisor(projectId, doctorId);
    if (project.status !== ProjectStatus.PENDING_SUPERVISOR) {
      throw new BadRequestException('تمت معالجة الطلب مسبقاً');
    }

    project.status = ProjectStatus.APPROVED;
    project.lockedBy = new Types.ObjectId(doctorId);
    await project.save();

    await this.notifyTeam(
      project,
      NotificationType.APPROVAL,
      'موافقة المشرف',
      `وافق الدكتور على مشروع "${project.title}"`,
    );

    return project;
  }

  async rejectSupervisor(projectId: string, doctorId: string, reason?: string) {
    const project = await this.assertSupervisor(projectId, doctorId);
    if (project.status !== ProjectStatus.PENDING_SUPERVISOR) {
      throw new BadRequestException('تمت معالجة الطلب مسبقاً');
    }

    project.status = ProjectStatus.REJECTED;
    await project.save();

    await this.notifyTeam(
      project,
      NotificationType.REJECTION,
      'رفض المشرف',
      reason || `رفض الدكتور مشروع "${project.title}"`,
    );

    return project;
  }

  private async findActiveMembership(studentId: string, excludeProjectId?: string) {
    const oid = new Types.ObjectId(studentId);
    const filter: Record<string, unknown> = {
      memberIds: oid,
      status: { $in: this.activeTeamStatuses },
    };
    if (excludeProjectId) {
      filter._id = { $ne: new Types.ObjectId(excludeProjectId) };
    }
    return this.projectModel.findOne(filter).exec();
  }

  private refId(value: unknown): string {
    if (!value) return '';
    if (typeof value === 'object' && value !== null && '_id' in value) {
      return String((value as { _id: unknown })._id);
    }
    return String(value);
  }

  private isPopulatedUser(
    value: unknown,
  ): value is { _id: unknown; name: string; email?: string; studentId?: string } {
    return (
      typeof value === 'object' &&
      value !== null &&
      'name' in value &&
      typeof (value as { name: unknown }).name === 'string'
    );
  }

  private async hydrateMemberIds(project: ProjectDocument) {
    const members = project.memberIds as unknown[];
    if (members.every((m) => this.isPopulatedUser(m))) return;

    const ids = members.map((m) => this.refId(m));
    const users = await this.userModel
      .find({ _id: { $in: ids } })
      .select('name email studentId')
      .lean()
      .exec();

    const byId = new Map(users.map((u) => [String(u._id), u]));
    project.memberIds = ids.map(
      (id) => byId.get(id) ?? new Types.ObjectId(id),
    ) as unknown as Types.ObjectId[];
  }

  private async assertOwner(projectId: string, ownerId: string) {
    const project = await this.projectModel.findById(projectId).exec();
    if (!project) throw new NotFoundException('المشروع غير موجود');
    if (String(project.ownerId) !== ownerId) {
      throw new ForbiddenException('أنت لست مالك المشروع');
    }
    return project;
  }

  private async assertSupervisor(projectId: string, doctorId: string) {
    const project = await this.projectModel.findById(projectId).exec();
    if (!project) throw new NotFoundException('المشروع غير موجود');
    if (String(project.supervisorId) !== doctorId) {
      throw new ForbiddenException('لست المشرف المعيّن');
    }
    return project;
  }

  private async notifyTeam(
    project: ProjectDocument,
    type: NotificationType,
    title: string,
    message: string,
  ) {
    for (const memberId of project.memberIds) {
      await this.notificationsService.create({
        userId: String(memberId),
        type,
        title,
        message,
      });
    }
  }
}
