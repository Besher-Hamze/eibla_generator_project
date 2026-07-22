import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { AuthModule } from './auth/auth.module';
import { UsersModule } from './users/users.module';
import { ProjectsModule } from './projects/projects.module';
import { ProjectRequestsModule } from './project-requests/project-requests.module';
import { NotificationsModule } from './notifications/notifications.module';
import { FeedbackModule } from './feedback/feedback.module';
import { InvitationsModule } from './invitations/invitations.module';
import { AiModule } from './ai/ai.module';
import { AdminModule } from './admin/admin.module';
import { SeedService } from './seed/seed.service';
import { User, UserSchema } from './users/schemas/user.schema';
import { Project, ProjectSchema } from './projects/schemas/project.schema';
import { ApprovalGuard } from './auth/guards/approval.guard';
import { JwtAuthGuard } from './auth/guards/jwt-auth.guard';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    MongooseModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        uri:
          config.get<string>('MONGODB_URI') ||
          'mongodb://localhost:27017/ebla_projects',
      }),
    }),
    MongooseModule.forFeature([
      { name: User.name, schema: UserSchema },
      { name: Project.name, schema: ProjectSchema },
    ]),
    AuthModule,
    UsersModule,
    ProjectsModule,
    ProjectRequestsModule,
    NotificationsModule,
    FeedbackModule,
    InvitationsModule,
    AiModule,
    AdminModule,
  ],
  providers: [
    SeedService,
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: ApprovalGuard },
  ],
})
export class AppModule {}
