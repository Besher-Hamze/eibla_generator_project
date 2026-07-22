import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';
import { ProjectStatus } from '../../common/enums';

export type ProjectDocument = Project & Document;

@Schema({ timestamps: true })
export class Project {
  @Prop({ required: true, trim: true })
  title: string;

  @Prop({ required: true })
  description: string;

  @Prop({ type: [String], default: [] })
  technologies: string[];

  @Prop({ enum: ProjectStatus, default: ProjectStatus.AVAILABLE })
  status: ProjectStatus;

  @Prop({ default: 3, min: 1 })
  maxStudents: number;

  @Prop({ default: 0, min: 0 })
  enrolledCount: number;

  @Prop({ type: Types.ObjectId, ref: 'User', default: null })
  lockedBy: Types.ObjectId | null;

  @Prop({ type: Types.ObjectId, ref: 'User', default: null })
  createdBy: Types.ObjectId | null;

  @Prop({ type: Types.ObjectId, ref: 'User', default: null })
  ownerId: Types.ObjectId | null;

  @Prop({ type: Types.ObjectId, ref: 'User', default: null })
  supervisorId: Types.ObjectId | null;

  @Prop({ type: [{ type: Types.ObjectId, ref: 'User' }], default: [] })
  memberIds: Types.ObjectId[];

  @Prop({ default: false })
  aiGenerated: boolean;

  @Prop({ default: '' })
  sourcePdf: string;
}

export const ProjectSchema = SchemaFactory.createForClass(Project);
