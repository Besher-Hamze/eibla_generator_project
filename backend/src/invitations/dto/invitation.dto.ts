import { IsArray, IsInt, IsNotEmpty, IsOptional, IsString, Max, Min } from 'class-validator';

export class CreateStudentProjectDto {
  @IsString()
  @IsNotEmpty()
  title: string;

  @IsString()
  @IsNotEmpty()
  description: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  technologies?: string[];

  @IsInt()
  @Min(2)
  @Max(10)
  maxStudents: number;
}

export class UpdateStudentProjectDto {
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  title?: string;

  @IsOptional()
  @IsString()
  @IsNotEmpty()
  description?: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  technologies?: string[];

  @IsOptional()
  @IsInt()
  @Min(2)
  @Max(10)
  maxStudents?: number;
}

export class SendInvitationsDto {
  @IsArray()
  @IsString({ each: true })
  studentIds: string[];

  @IsOptional()
  @IsString()
  message?: string;
}

export class SubmitSupervisorDto {
  @IsString()
  @IsNotEmpty()
  doctorId: string;
}
