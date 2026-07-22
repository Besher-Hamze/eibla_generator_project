import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document } from 'mongoose';
import { UserRole, UserApprovalStatus } from '../../common/enums';

export type UserDocument = User & Document;

@Schema({ timestamps: true })
export class User {
  @Prop({ required: true, trim: true })
  name: string;

  @Prop({ required: true, unique: true, lowercase: true, trim: true })
  email: string;

  @Prop({ required: true })
  password: string;

  @Prop({ required: true, enum: UserRole })
  role: UserRole;

  @Prop({ trim: true, default: '' })
  department: string;

  @Prop({ trim: true, default: '' })
  studentId: string;

  @Prop({ enum: UserApprovalStatus, default: UserApprovalStatus.PENDING })
  approvalStatus: UserApprovalStatus;
}

export const UserSchema = SchemaFactory.createForClass(User);
