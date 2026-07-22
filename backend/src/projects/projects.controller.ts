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
import { ProjectsService } from './projects.service';
import { AiService } from '../ai/ai.service';
import { CreateProjectDto, UpdateProjectDto, AiSuggestDto, AiFromPdfDto } from './dto/project.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { UserRole, ProjectStatus } from '../common/enums';

@Controller('projects')
@UseGuards(JwtAuthGuard)
export class ProjectsController {
  constructor(
    private projectsService: ProjectsService,
    private aiService: AiService,
  ) {}

  @Get()
  findAll(@Query('status') status?: ProjectStatus) {
    return this.projectsService.findAll(status);
  }

  @Get('available')
  findAvailable() {
    return this.projectsService.findAvailable();
  }

  @Get(':id')
  findOne(@Param('id') id: string) {
    return this.projectsService.findOne(id);
  }

  @Post()
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  create(@Body() dto: CreateProjectDto, @CurrentUser() user: { userId: string }) {
    return this.projectsService.create(dto, user.userId);
  }

  @Patch(':id')
  @UseGuards(RolesGuard)
  @Roles(UserRole.DOCTOR)
  update(@Param('id') id: string, @Body() dto: UpdateProjectDto) {
    return this.projectsService.update(id, dto);
  }

  @Post('ai/suggest')
  suggest(@Body() dto: AiSuggestDto) {
    return this.aiService.suggestProject(dto.topic);
  }

  @Post('ai/from-pdf')
  fromPdf(@Body() dto: AiFromPdfDto, @CurrentUser() user: { userId: string }) {
    return this.aiService.buildFromPdf(dto.pdfText, user.userId);
  }
}
