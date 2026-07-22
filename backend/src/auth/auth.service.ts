import { Injectable, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import { UsersService } from '../users/users.service';
import { LoginDto, RegisterDto } from './dto/auth.dto';
import { UserApprovalStatus, UserRole } from '../common/enums';

@Injectable()
export class AuthService {
  constructor(
    private usersService: UsersService,
    private jwtService: JwtService,
  ) {}

  async register(dto: RegisterDto) {
    const existing = await this.usersService.findByEmail(dto.email);
    if (existing) {
      throw new UnauthorizedException('البريد الإلكتروني مستخدم مسبقاً');
    }
    const hashed = await bcrypt.hash(dto.password, 10);
    const user = await this.usersService.create({
      ...dto,
      password: hashed,
      approvalStatus: UserApprovalStatus.PENDING,
    });

    return {
      message: 'تم إرسال طلب التسجيل. سجّل دخولك لاحقاً لمتابعة حالة الموافقة.',
      user: this.toPublicUser(user),
    };
  }

  async login(dto: LoginDto) {
    const user = await this.usersService.findByEmailWithPassword(dto.email);
    if (!user) {
      throw new UnauthorizedException('بيانات الدخول غير صحيحة');
    }
    const valid = await bcrypt.compare(dto.password, user.password);
    if (!valid) {
      throw new UnauthorizedException('بيانات الدخول غير صحيحة');
    }
    return this.buildAuthResponse(user);
  }

  async me(userId: string) {
    const user = await this.usersService.findById(userId);
    if (!user) throw new UnauthorizedException('المستخدم غير موجود');
    return this.toPublicUser(user);
  }

  private buildAuthResponse(user: {
    _id: unknown;
    name: string;
    email: string;
    role: UserRole;
    department?: string;
    studentId?: string;
    approvalStatus?: UserApprovalStatus;
  }) {
    const payload = {
      sub: String(user._id),
      email: user.email,
      role: user.role,
    };
    return {
      accessToken: this.jwtService.sign(payload),
      user: this.toPublicUser(user),
    };
  }

  private toPublicUser(user: {
    _id: unknown;
    name: string;
    email: string;
    role: UserRole;
    department?: string;
    studentId?: string;
    approvalStatus?: UserApprovalStatus;
  }) {
    return {
      id: String(user._id),
      name: user.name,
      email: user.email,
      role: user.role,
      department: user.department || '',
      studentId: user.studentId || '',
      approvalStatus: user.approvalStatus || UserApprovalStatus.PENDING,
    };
  }
}
