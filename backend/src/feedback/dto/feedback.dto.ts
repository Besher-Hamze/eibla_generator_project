import { IsArray, IsNotEmpty, IsOptional, IsString, ValidateNested } from 'class-validator';
import { Type } from 'class-transformer';

export class CreateFeedbackDto {
  @IsString()
  @IsNotEmpty()
  projectRequestId: string;

  @IsString()
  @IsNotEmpty()
  message: string;
}

class AiHistoryMessageDto {
  @IsString()
  role: string;

  @IsString()
  content: string;
}

export class AiChatDto {
  @IsString()
  @IsNotEmpty()
  message: string;

  @IsOptional()
  @IsString()
  context?: string;

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => AiHistoryMessageDto)
  history?: AiHistoryMessageDto[];

  @IsOptional()
  @IsString()
  model?: string;
}
