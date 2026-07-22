import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ProjectRequestsService } from './project-requests.service';
import { CreateProjectRequestDto, ReviewRequestDto, RejectRequestDto } from './dto/project-request.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { UserRole } from '../common/enums';

@Controller('requests')
@UseGuards(JwtAuthGuard)
export class ProjectRequestsController {
  constructor(private requestsService: ProjectRequestsService) {}

  @Post()
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  create(
    @CurrentUser() user: { userId: string },
    @Body() dto: CreateProjectRequestDto,
  ) {
    return this.requestsService.create(user.userId, dto);
  }

  @Get('my')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  myRequests(@CurrentUser() user: { userId: string }) {
    return this.requestsService.findMyRequests(user.userId);
  }

  @Get('pending')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  pending() {
    return this.requestsService.findPendingForDoctor();
  }

  @Get('doctor')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  doctorRequests(@CurrentUser() user: { userId: string }) {
    return this.requestsService.findDoctorRequests(user.userId);
  }

  @Get(':id')
  findOne(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string; role: string },
  ) {
    return this.requestsService.findOne(id, user.userId, user.role);
  }

  @Patch(':id/approve')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  approve(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
    @Body() dto: ReviewRequestDto,
  ) {
    return this.requestsService.approve(id, user.userId, dto);
  }

  @Patch(':id/reject')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  reject(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
    @Body() dto: RejectRequestDto,
  ) {
    return this.requestsService.reject(id, user.userId, dto);
  }
}
