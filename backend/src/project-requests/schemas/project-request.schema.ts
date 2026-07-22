import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';
import { RequestStatus } from '../../common/enums';

export type ProjectRequestDocument = ProjectRequest & Document;

@Schema({ timestamps: true })
export class ProjectRequest {
  @Prop({ type: Types.ObjectId, ref: 'Project', required: true })
  projectId: Types.ObjectId;

  @Prop({ type: Types.ObjectId, ref: 'User', required: true })
  studentId: Types.ObjectId;

  @Prop({ type: Types.ObjectId, ref: 'User', default: null })
  doctorId: Types.ObjectId | null;

  @Prop({ enum: RequestStatus, default: RequestStatus.PENDING })
  status: RequestStatus;

  @Prop({ default: '' })
  studentNote: string;
}

export const ProjectRequestSchema = SchemaFactory.createForClass(ProjectRequest);
ProjectRequestSchema.index({ projectId: 1, studentId: 1 }, { unique: true });
