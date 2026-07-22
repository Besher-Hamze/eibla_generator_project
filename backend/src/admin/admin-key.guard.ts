import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

@Injectable()
export class AdminKeyGuard implements CanActivate {
  constructor(private config: ConfigService) {}

  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest();
    const key = req.headers['x-admin-key'] as string | undefined;
    const secret = this.config.get<string>('ADMIN_SECRET') || 'ebla-admin-2024';
    if (!key || key !== secret) {
      throw new UnauthorizedException('مفتاح المدير غير صحيح');
    }
    return true;
  }
}
