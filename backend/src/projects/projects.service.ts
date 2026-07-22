import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { Project, ProjectDocument } from './schemas/project.schema';
import { CreateProjectDto, UpdateProjectDto } from './dto/project.dto';
import { ProjectStatus } from '../common/enums';

@Injectable()
export class ProjectsService {
  constructor(
    @InjectModel(Project.name) private projectModel: Model<ProjectDocument>,
  ) {}

  create(dto: CreateProjectDto, userId?: string) {
    return this.projectModel.create({
      ...dto,
      createdBy: userId ? new Types.ObjectId(userId) : null,
    });
  }

  findAll(status?: ProjectStatus) {
    const filter = status ? { status } : {};
    return this.projectModel
      .find(filter)
      .populate('lockedBy', 'name email department')
      .sort({ createdAt: -1 })
      .exec();
  }

  findAvailable() {
    return this.projectModel
      .find({ status: ProjectStatus.AVAILABLE })
      .sort({ createdAt: -1 })
      .exec();
  }

  async findOne(id: string) {
    const project = await this.projectModel
      .findById(id)
      .populate('lockedBy', 'name email department')
      .exec();
    if (!project) throw new NotFoundException('المشروع غير موجود');
    return project;
  }

  async update(id: string, dto: UpdateProjectDto) {
    const project = await this.projectModel
      .findByIdAndUpdate(id, dto, { new: true })
      .exec();
    if (!project) throw new NotFoundException('المشروع غير موجود');
    return project;
  }

  async lockProject(projectId: string, doctorId: string, maxStudents?: number) {
    const update: Partial<Project> = {
      status: ProjectStatus.LOCKED,
      lockedBy: new Types.ObjectId(doctorId),
    };
    if (maxStudents) update.maxStudents = maxStudents;
    const project = await this.projectModel
      .findOneAndUpdate(
        { _id: projectId, status: ProjectStatus.AVAILABLE },
        update,
        { new: true },
      )
      .exec();
    return project;
  }

  async incrementEnrollment(projectId: string) {
    return this.projectModel
      .findByIdAndUpdate(projectId, { $inc: { enrolledCount: 1 } }, { new: true })
      .exec();
  }
}
