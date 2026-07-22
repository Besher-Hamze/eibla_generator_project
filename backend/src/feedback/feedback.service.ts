import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { Feedback, FeedbackDocument } from './schemas/feedback.schema';
import { CreateFeedbackDto } from './dto/feedback.dto';
import {
  ProjectRequest,
  ProjectRequestDocument,
} from '../project-requests/schemas/project-request.schema';
import { NotificationsService } from '../notifications/notifications.service';
import { NotificationType } from '../common/enums';

@Injectable()
export class FeedbackService {
  constructor(
    @InjectModel(Feedback.name) private feedbackModel: Model<FeedbackDocument>,
    @InjectModel(ProjectRequest.name)
    private requestModel: Model<ProjectRequestDocument>,
    private notificationsService: NotificationsService,
  ) {}

  async create(doctorId: string, dto: CreateFeedbackDto) {
    const request = await this.requestModel.findById(dto.projectRequestId).exec();
    if (!request) throw new NotFoundException('الطلب غير موجود');

    const feedback = await this.feedbackModel.create({
      projectRequestId: new Types.ObjectId(dto.projectRequestId),
      doctorId: new Types.ObjectId(doctorId),
      studentId: request.studentId,
      message: dto.message,
    });

    await this.notificationsService.create({
      userId: String(request.studentId),
      type: NotificationType.FEEDBACK,
      title: 'ملاحظات من المشرف',
      message: dto.message.slice(0, 120) + (dto.message.length > 120 ? '...' : ''),
      relatedRequestId: dto.projectRequestId,
    });

    return feedback;
  }

  findForStudent(studentId: string) {
    return this.feedbackModel
      .find({ studentId })
      .populate('doctorId', 'name email')
      .populate('projectRequestId')
      .sort({ createdAt: -1 })
      .exec();
  }

  findForRequest(requestId: string, userId: string) {
    return this.feedbackModel
      .find({ projectRequestId: requestId })
      .populate('doctorId', 'name email')
      .exec()
      .then((items) => {
        const allowed = items.some(
          (f) =>
            String(f.studentId) === userId || String(f.doctorId) === userId,
        );
        if (!allowed && items.length) {
          throw new ForbiddenException('غير مصرح');
        }
        return items;
      });
  }
}
