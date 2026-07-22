import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { ProjectRequest, ProjectRequestDocument } from './schemas/project-request.schema';
import { CreateProjectRequestDto, ReviewRequestDto, RejectRequestDto } from './dto/project-request.dto';
import { ProjectsService } from '../projects/projects.service';
import { NotificationsService } from '../notifications/notifications.service';
import { RequestStatus, NotificationType, ProjectStatus, UserRole } from '../common/enums';

@Injectable()
export class ProjectRequestsService {
  constructor(
    @InjectModel(ProjectRequest.name)
    private requestModel: Model<ProjectRequestDocument>,
    private projectsService: ProjectsService,
    private notificationsService: NotificationsService,
  ) {}

  async create(studentId: string, dto: CreateProjectRequestDto) {
    const project = await this.projectsService.findOne(dto.projectId);
    if (project.status !== ProjectStatus.AVAILABLE) {
      throw new BadRequestException('المشروع غير متاح — تم قبوله من دكتور آخر');
    }
    if (project.enrolledCount >= project.maxStudents) {
      throw new BadRequestException('اكتمل عدد الطلاب لهذا المشروع');
    }

    const existing = await this.requestModel.findOne({
      projectId: dto.projectId,
      studentId,
      status: { $in: [RequestStatus.PENDING, RequestStatus.APPROVED] },
    });
    if (existing) {
      throw new ConflictException('لديك طلب قائم لهذا المشروع');
    }

    return this.requestModel.create({
      projectId: new Types.ObjectId(dto.projectId),
      studentId: new Types.ObjectId(studentId),
      studentNote: dto.studentNote || '',
    });
  }

  findMyRequests(studentId: string) {
    return this.requestModel
      .find({ studentId })
      .populate('projectId')
      .populate('doctorId', 'name email department')
      .sort({ createdAt: -1 })
      .exec();
  }

  findPendingForDoctor() {
    return this.requestModel
      .find({ status: RequestStatus.PENDING })
      .populate('projectId')
      .populate('studentId', 'name email studentId department')
      .sort({ createdAt: -1 })
      .exec();
  }

  findDoctorRequests(doctorId: string) {
    return this.requestModel
      .find({ doctorId })
      .populate('projectId')
      .populate('studentId', 'name email studentId')
      .sort({ createdAt: -1 })
      .exec();
  }

  async approve(requestId: string, doctorId: string, dto: ReviewRequestDto) {
    const request = await this.requestModel.findById(requestId).exec();
    if (!request) throw new NotFoundException('الطلب غير موجود');
    if (request.status !== RequestStatus.PENDING) {
      throw new BadRequestException('تمت معالجة هذا الطلب مسبقاً');
    }

    const project = await this.projectsService.findOne(String(request.projectId));
    if (project.status === ProjectStatus.LOCKED && String(project.lockedBy) !== doctorId) {
      throw new ForbiddenException('المشروع مقفول لدكتور آخر');
    }

    const locked = await this.projectsService.lockProject(
      String(request.projectId),
      doctorId,
      dto.maxStudents,
    );
    if (!locked) {
      throw new BadRequestException('فشل قفل المشروع — ربما قبله دكتور آخر');
    }

    request.status = RequestStatus.APPROVED;
    request.doctorId = new Types.ObjectId(doctorId);
    await request.save();
    await this.projectsService.incrementEnrollment(String(request.projectId));

    await this.notificationsService.create({
      userId: String(request.studentId),
      type: NotificationType.APPROVAL,
      title: 'تمت الموافقة على طلبك',
      message: `تم قبول طلبك للمشروع "${project.title}". أول دكتور يقبل يقفل المشروع.`,
      relatedRequestId: String(request._id),
    });

    return request.populate(['projectId', 'studentId', 'doctorId']);
  }

  async reject(requestId: string, doctorId: string, dto: RejectRequestDto) {
    const request = await this.requestModel.findById(requestId).exec();
    if (!request) throw new NotFoundException('الطلب غير موجود');
    if (request.status !== RequestStatus.PENDING) {
      throw new BadRequestException('تمت معالجة هذا الطلب مسبقاً');
    }

    request.status = RequestStatus.REJECTED;
    request.doctorId = new Types.ObjectId(doctorId);
    await request.save();

    const project = await this.projectsService.findOne(String(request.projectId));

    await this.notificationsService.create({
      userId: String(request.studentId),
      type: NotificationType.REJECTION,
      title: 'تم رفض طلبك',
      message: dto.reason || `تم رفض طلبك للمشروع "${project.title}".`,
      relatedRequestId: String(request._id),
    });

    return request.populate(['projectId', 'studentId', 'doctorId']);
  }

  async findOne(id: string, userId: string, role: string) {
    const request = await this.requestModel
      .findById(id)
      .populate('projectId')
      .populate('studentId', 'name email studentId')
      .populate('doctorId', 'name email')
      .exec();
    if (!request) throw new NotFoundException('الطلب غير موجود');

    const isOwner =
      String(request.studentId) === userId ||
      String(request.doctorId) === userId;
    if (role !== UserRole.DOCTOR && !isOwner) {
      throw new ForbiddenException('غير مصرح');
    }
    return request;
  }
}
