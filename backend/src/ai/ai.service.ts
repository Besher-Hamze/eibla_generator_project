import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ProjectsService } from '../projects/projects.service';
import { RagClientService, RagMessage } from './rag-client.service';

function parseTechnologies(raw: string): string[] {
  if (!raw) return [];
  return raw
    .split(/[,،;|]/)
    .map((t) => t.trim())
    .filter(Boolean);
}

@Injectable()
export class AiService {
  constructor(
    private ragClient: RagClientService,
    private projectsService: ProjectsService,
  ) {}

  private async withRag<T>(action: () => Promise<T>): Promise<T> {
    try {
      return await action();
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      throw new ServiceUnavailableException(
        `خدمة RAG (server.py) غير متاحة. شغّل: python server.py — ${msg}`,
      );
    }
  }

  suggestProject(topic: string) {
    return this.withRag(async () => {
      const [{ results }, chat] = await Promise.all([
        this.ragClient.search(`مشاريع تخرج في مجال ${topic}`, 5),
        this.ragClient.chat(`اقترح فكرة مشروع تخرج مبتكرة في مجال: ${topic}`),
      ]);

      return {
        topic,
        source: 'rag',
        suggestions: results.map((r) => ({
          title: r.title,
          description: r.description,
          technologies: parseTechnologies(r.technologies),
          score: r.score,
        })),
        aiIdea: chat.message,
      };
    });
  }

  buildFromPdf(pdfText: string, userId: string) {
    return this.withRag(async () => {
      const excerpt = pdfText.slice(0, 3500);
      const [chat, search] = await Promise.all([
        this.ragClient.chat(
          `حلل النص التالي من ملف PDF واقترح مشروع تخرج (عنوان، وصف، تقنيات):\n\n${excerpt}`,
        ),
        this.ragClient.search(excerpt.slice(0, 400), 1),
      ]);

      const similar = search.results[0];
      const title =
        similar?.title ||
        this.extractField(chat.message, 'عنوان') ||
        'مشروع مستخرج من PDF';
      const description =
        similar?.description ||
        this.extractField(chat.message, 'وصف') ||
        chat.message.slice(0, 800);

      let technologies = similar
        ? parseTechnologies(similar.technologies)
        : parseTechnologies(this.extractField(chat.message, 'تقنيات'));
      if (!technologies.length) {
        technologies = ['Flutter', 'NestJS', 'MongoDB'];
      }

      const project = await this.projectsService.create(
        {
          title,
          description,
          technologies,
          aiGenerated: true,
        },
        userId,
      );

      return {
        message: 'تم إنشاء مسودة مشروع من PDF عبر RAG',
        aiAnalysis: chat.message,
        project,
      };
    });
  }

  chat(message: string, context?: string, history: RagMessage[] = [], model?: string) {
    return this.withRag(async () => {
      const query = context ? `${context}\n\n${message}` : message;
      const [{ message: reply }, { results }] = await Promise.all([
        this.ragClient.chat(query, history, model),
        this.ragClient.search(message, 3),
      ]);

      return {
        reply,
        relatedProjects: results.map((r) => ({
          title: r.title,
          description: r.description,
        })),
        suggestions: [
          'اقترح مشروع ذكاء اصطناعي',
          'أفكار تطبيقات موبايل',
          'مشاريع IoT',
        ],
        source: 'rag',
      };
    });
  }

  getModels() {
    return this.ragClient.getModels();
  }

  health() {
    return this.ragClient.isHealthy().then((ok) => ({
      ragAvailable: ok,
      ragUrl: process.env.RAG_SERVICE_URL || 'http://localhost:8000',
    }));
  }

  private extractField(text: string, keyword: string): string {
    const lineMatch = text.match(
      new RegExp(`${keyword}\\s*[:：]\\s*(.+)$`, 'im'),
    );
    return lineMatch?.[1]?.trim() || '';
  }
}
