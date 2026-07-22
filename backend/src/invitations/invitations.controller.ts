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
import { InvitationsService } from './invitations.service';
import {
  CreateStudentProjectDto,
  SendInvitationsDto,
  SubmitSupervisorDto,
  UpdateStudentProjectDto,
} from './dto/invitation.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { UserRole } from '../common/enums';

@Controller('team-projects')
@UseGuards(JwtAuthGuard)
export class InvitationsController {
  constructor(private invitationsService: InvitationsService) {}

  @Post()
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  createProject(
    @CurrentUser() user: { userId: string },
    @Body() dto: CreateStudentProjectDto,
  ) {
    return this.invitationsService.createStudentProject(user.userId, dto);
  }

  @Get('my')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  myProjects(@CurrentUser() user: { userId: string }) {
    return this.invitationsService.findMyProjects(user.userId);
  }

  @Get('my/active')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  myActiveProject(@CurrentUser() user: { userId: string }) {
    return this.invitationsService.findMyProject(user.userId);
  }

  @Patch(':id')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  updateProject(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateStudentProjectDto,
  ) {
    return this.invitationsService.updateStudentProject(id, user.userId, dto);
  }

  @Get('joined')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  joinedProjects(@CurrentUser() user: { userId: string }) {
    return this.invitationsService.findJoinedProjects(user.userId);
  }

  @Get('invitations/received')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  receivedInvitations(@CurrentUser() user: { userId: string }) {
    return this.invitationsService.findReceivedInvitations(user.userId);
  }

  @Get('supervisor/pending')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  supervisorPending(@CurrentUser() user: { userId: string }) {
    return this.invitationsService.findSupervisorPending(user.userId);
  }

  @Get('supervisor/handled')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  supervisorHandled(@CurrentUser() user: { userId: string }) {
    return this.invitationsService.findSupervisorHandled(user.userId);
  }

  @Get('supervisor/projects')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  supervisorProjects(
    @CurrentUser() user: { userId: string },
    @Query('status') status?: string,
  ) {
    return this.invitationsService.findAllSupervisorProjects(user.userId, status);
  }

  @Patch('invitations/:id/accept')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  acceptInvitation(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
  ) {
    return this.invitationsService.respondInvitation(id, user.userId, true);
  }

  @Patch('invitations/:id/reject')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  rejectInvitation(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
  ) {
    return this.invitationsService.respondInvitation(id, user.userId, false);
  }

  @Get(':id')
  projectDetail(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
  ) {
    return this.invitationsService.getProjectDetail(id, user.userId);
  }

  @Post(':id/invite')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  invite(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
    @Body() dto: SendInvitationsDto,
  ) {
    return this.invitationsService.sendInvitations(id, user.userId, dto);
  }

  @Post(':id/submit-supervisor')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  submitSupervisor(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
    @Body() dto: SubmitSupervisorDto,
  ) {
    return this.invitationsService.submitToSupervisor(id, user.userId, dto);
  }

  @Patch(':id/supervisor/approve')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  approveSupervisor(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
  ) {
    return this.invitationsService.approveSupervisor(id, user.userId);
  }

  @Patch(':id/supervisor/reject')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  rejectSupervisor(
    @Param('id') id: string,
    @CurrentUser() user: { userId: string },
    @Body() body: { reason?: string },
  ) {
    return this.invitationsService.rejectSupervisor(id, user.userId, body.reason);
  }
}
