import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { FeedbackService } from './feedback.service';
import { CreateFeedbackDto } from './dto/feedback.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { UserRole } from '../common/enums';

@Controller('feedback')
@UseGuards(JwtAuthGuard)
export class FeedbackController {
  constructor(private feedbackService: FeedbackService) {}

  @Post()
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  create(
    @CurrentUser() user: { userId: string },
    @Body() dto: CreateFeedbackDto,
  ) {
    return this.feedbackService.create(user.userId, dto);
  }

  @Get('my')
  @UseGuards(RolesGuard)
  @Roles(UserRole.STUDENT)
  myFeedback(@CurrentUser() user: { userId: string }) {
    return this.feedbackService.findForStudent(user.userId);
  }

  @Get('request/:requestId')
  findForRequest(
    @Param('requestId') requestId: string,
    @CurrentUser() user: { userId: string },
  ) {
    return this.feedbackService.findForRequest(requestId, user.userId);
  }
}
