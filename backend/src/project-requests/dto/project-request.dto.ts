import { IsInt, IsNotEmpty, IsOptional, IsString, Max, Min } from 'class-validator';

export class CreateProjectRequestDto {
  @IsString()
  @IsNotEmpty()
  projectId: string;

  @IsOptional()
  @IsString()
  studentNote?: string;
}

export class ReviewRequestDto {
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  maxStudents?: number;
}

export class RejectRequestDto {
  @IsOptional()
  @IsString()
  reason?: string;
}
