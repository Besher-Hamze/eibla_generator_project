import { Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import { ProjectRequest, ProjectRequestSchema } from './schemas/project-request.schema';
import { ProjectRequestsService } from './project-requests.service';
import { ProjectRequestsController } from './project-requests.controller';
import { ProjectsModule } from '../projects/projects.module';
import { NotificationsModule } from '../notifications/notifications.module';

@Module({
  imports: [
    MongooseModule.forFeature([
      { name: ProjectRequest.name, schema: ProjectRequestSchema },
    ]),
    ProjectsModule,
    NotificationsModule,
  ],
  providers: [ProjectRequestsService],
  controllers: [ProjectRequestsController],
})
export class ProjectRequestsModule {}
