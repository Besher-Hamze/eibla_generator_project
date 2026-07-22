import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { User, UserDocument } from './schemas/user.schema';
import { RegisterDto } from '../auth/dto/auth.dto';
import { UserApprovalStatus, UserRole } from '../common/enums';

@Injectable()
export class UsersService {
  constructor(@InjectModel(User.name) private userModel: Model<UserDocument>) {}

  create(data: RegisterDto & { password: string; approvalStatus?: UserApprovalStatus }) {
    return this.userModel.create(data);
  }

  findByEmail(email: string) {
    return this.userModel.findOne({ email: email.toLowerCase() }).exec();
  }

  findByEmailWithPassword(email: string) {
    return this.userModel.findOne({ email: email.toLowerCase() }).exec();
  }

  findById(id: string) {
    return this.userModel.findById(id).select('-password').exec();
  }

  findDoctors() {
    return this.userModel
      .find({ role: UserRole.DOCTOR, approvalStatus: UserApprovalStatus.APPROVED })
      .select('-password')
      .sort({ name: 1 })
      .exec();
  }

  findStudents(excludeId?: string) {
    const filter: Record<string, unknown> = {
      role: UserRole.STUDENT,
      approvalStatus: UserApprovalStatus.APPROVED,
    };
    if (excludeId) filter._id = { $ne: excludeId };
    return this.userModel
      .find(filter)
      .select('-password')
      .sort({ name: 1 })
      .exec();
  }
}
