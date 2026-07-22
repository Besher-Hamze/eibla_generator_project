import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { AdminService } from './admin.service';
import { AdminKeyGuard } from './admin-key.guard';
import { Public } from '../auth/decorators/public.decorator';
import { AdminLoginDto } from './dto/admin-login.dto';

@Controller('admin')
@Public()
export class AdminController {
  constructor(private adminService: AdminService) {}

  @Post('login')
  login(@Body() dto: AdminLoginDto) {
    return this.adminService.login(dto);
  }

  @Get('stats')
  @UseGuards(AdminKeyGuard)
  stats() {
    return this.adminService.getStats();
  }

  @Get('registrations')
  @UseGuards(AdminKeyGuard)
  list(
    @Query('status') status?: string,
    @Query('role') role?: string,
  ) {
    return this.adminService.listRegistrations(status, role);
  }

  @Patch('registrations/:id/approve')
  @UseGuards(AdminKeyGuard)
  approve(@Param('id') id: string) {
    return this.adminService.setApproval(id, true);
  }

  @Patch('registrations/:id/reject')
  @UseGuards(AdminKeyGuard)
  reject(@Param('id') id: string) {
    return this.adminService.setApproval(id, false);
  }
}
