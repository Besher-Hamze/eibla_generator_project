import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { UsersService } from '../../users/users.service';
import {
  IS_PUBLIC_KEY,
  SKIP_APPROVAL_KEY,
} from '../decorators/public.decorator';
import { UserApprovalStatus } from '../../common/enums';

@Injectable()
export class ApprovalGuard implements CanActivate {
  constructor(
    private reflector: Reflector,
    private usersService: UsersService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;

    const skipApproval = this.reflector.getAllAndOverride<boolean>(
      SKIP_APPROVAL_KEY,
      [context.getHandler(), context.getClass()],
    );

    const req = context.switchToHttp().getRequest();
    const jwtUser = req.user as { userId?: string } | undefined;
    if (!jwtUser?.userId) return true;

    const dbUser = await this.usersService.findById(jwtUser.userId);
    if (!dbUser) throw new ForbiddenException('المستخدم غير موجود');

    if (skipApproval) return true;

    if (dbUser.approvalStatus === UserApprovalStatus.APPROVED) return true;

    if (dbUser.approvalStatus === UserApprovalStatus.PENDING) {
      throw new ForbiddenException('حسابك بانتظار موافقة الإدارة');
    }

    throw new ForbiddenException('تم رفض طلب تسجيل حسابك');
  }
}
