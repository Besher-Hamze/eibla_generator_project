import { Module, forwardRef } from '@nestjs/common';
import { AiService } from './ai.service';
import { AiController } from './ai.controller';
import { RagClientService } from './rag-client.service';
import { ProjectsModule } from '../projects/projects.module';

@Module({
  imports: [forwardRef(() => ProjectsModule)],
  providers: [AiService, RagClientService],
  controllers: [AiController],
  exports: [AiService, RagClientService],
})
export class AiModule {}
