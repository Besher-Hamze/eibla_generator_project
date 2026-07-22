import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { AiService } from './ai.service';
import { AiChatDto } from '../feedback/dto/feedback.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';

@Controller('ai')
@UseGuards(JwtAuthGuard)
export class AiController {
  constructor(private aiService: AiService) {}

  @Get('models')
  models() {
    return this.aiService.getModels();
  }

  @Get('health')
  health() {
    return this.aiService.health();
  }

  @Post('chat')
  chat(@Body() dto: AiChatDto) {
    return this.aiService.chat(
      dto.message,
      dto.context,
      dto.history ?? [],
      dto.model,
    );
  }
}
