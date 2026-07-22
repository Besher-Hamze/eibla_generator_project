import {
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { User, UserDocument } from '../users/schemas/user.schema';
import { UserApprovalStatus, UserRole } from '../common/enums';
import { AdminLoginDto } from './dto/admin-login.dto';

@Injectable()
export class AdminService {
  constructor(
    @InjectModel(User.name) private userModel: Model<UserDocument>,
    private config: ConfigService,
  ) {}

  login(dto: AdminLoginDto) {
    const username =
      this.config.get<string>('ADMIN_USERNAME') || 'admin';
    const password =
      this.config.get<string>('ADMIN_PASSWORD') ||
      this.config.get<string>('ADMIN_SECRET') ||
      'ebla-admin-2024';

    if (dto.username !== username || dto.password !== password) {
      throw new UnauthorizedException('اسم المستخدم أو كلمة المرور غير صحيحة');
    }

    const token =
      this.config.get<string>('ADMIN_SECRET') || 'ebla-admin-2024';

    return { ok: true, token, username };
  }

  async getStats() {
    const base = { role: { $in: [UserRole.STUDENT, UserRole.DOCTOR] } };

    const [pending, pendingStudents, pendingDoctors, approved, rejected, total] =
      await Promise.all([
        this.userModel.countDocuments({
          ...base,
          approvalStatus: UserApprovalStatus.PENDING,
        }),
        this.userModel.countDocuments({
          role: UserRole.STUDENT,
          approvalStatus: UserApprovalStatus.PENDING,
        }),
        this.userModel.countDocuments({
          role: UserRole.DOCTOR,
          approvalStatus: UserApprovalStatus.PENDING,
        }),
        this.userModel.countDocuments({
          ...base,
          approvalStatus: UserApprovalStatus.APPROVED,
        }),
        this.userModel.countDocuments({
          ...base,
          approvalStatus: UserApprovalStatus.REJECTED,
        }),
        this.userModel.countDocuments(base),
      ]);

    return {
      pending,
      pendingStudents,
      pendingDoctors,
      approved,
      rejected,
      total,
    };
  }

  listRegistrations(status?: string, role?: string) {
    const filter: Record<string, unknown> = {
      role: { $in: [UserRole.STUDENT, UserRole.DOCTOR] },
    };

    if (status && status !== 'all') {
      filter.approvalStatus = status;
    } else if (!status) {
      filter.approvalStatus = UserApprovalStatus.PENDING;
    }

    if (role && role !== 'all') {
      filter.role = role;
    }

    return this.userModel
      .find(filter)
      .select('-password')
      .sort({ createdAt: -1 })
      .exec();
  }

  async setApproval(id: string, approve: boolean) {
    const user = await this.userModel.findById(id).exec();
    if (!user) throw new NotFoundException('المستخدم غير موجود');

    user.approvalStatus = approve
      ? UserApprovalStatus.APPROVED
      : UserApprovalStatus.REJECTED;
    await user.save();

    const safe = user.toObject();
    delete (safe as { password?: string }).password;
    return safe;
  }
}
