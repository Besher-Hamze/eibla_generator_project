import { NestFactory } from '@nestjs/core';
import { ValidationPipe } from '@nestjs/common';
import { NestExpressApplication } from '@nestjs/platform-express';
import { join } from 'path';
import { AppModule } from './app.module';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  app.enableCors({ origin: true, credentials: true });
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: true,
    }),
  );
  app.setGlobalPrefix('api');

  app.useStaticAssets(join(process.cwd(), '..', 'admin'), {
    prefix: '/admin',
    index: 'index.html',
  });

  const port = process.env.PORT || 3000;
  await app.listen(port);
  console.log(`Ebla Projects API running on http://localhost:${port}/api`);
  console.log(`Admin panel: http://localhost:${port}/admin/`);
}
bootstrap();
