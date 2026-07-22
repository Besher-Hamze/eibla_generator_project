import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

export interface RagMessage {
  role: string;
  content: string;
}

export interface RagSearchResult {
  rank: number;
  title: string;
  description: string;
  technologies: string;
  full_text: string;
  score: number | null;
}

@Injectable()
export class RagClientService {
  private readonly logger = new Logger(RagClientService.name);
  private readonly baseUrl: string;
  private readonly model: string;
  private readonly timeoutMs: number;

  constructor(private config: ConfigService) {
    this.baseUrl =
      this.config.get<string>('RAG_SERVICE_URL') || 'http://localhost:8000';
    this.model =
      this.config.get<string>('RAG_MODEL') || 'qwen2.5:0.5b';
    this.timeoutMs = Number(this.config.get('RAG_TIMEOUT_MS') || 120000);
  }

  private async post<T>(path: string, body: unknown): Promise<T> {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), this.timeoutMs);

    try {
      const res = await fetch(`${this.baseUrl}${path}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
        signal: controller.signal,
      });

      const data = (await res.json().catch(() => ({}))) as Record<string, unknown>;

      if (!res.ok) {
        const detail = data.detail;
        const msg =
          typeof detail === 'string'
            ? detail
            : Array.isArray(detail)
              ? detail.map((d: { msg?: string }) => d.msg).join(', ')
              : res.statusText;
        throw new Error(msg || `RAG HTTP ${res.status}`);
      }

      return data as T;
    } catch (err) {
      const message =
        err instanceof Error ? err.message : 'Unknown RAG error';
      this.logger.error(`RAG ${path} failed: ${message}`);
      throw new Error(message);
    } finally {
      clearTimeout(timer);
    }
  }

  chat(query: string, history: RagMessage[] = [], model?: string) {
    return this.post<{ message: string }>('/api/chat', {
      query,
      history,
      model: model || this.model,
    });
  }

  async getModels() {
    try {
      const res = await fetch(`${this.baseUrl}/api/models`, {
        signal: AbortSignal.timeout(8000),
      });
      if (!res.ok) throw new Error('Failed to fetch models');
      return res.json() as Promise<{
        models: string[];
        default: string;
        error?: string;
      }>;
    } catch {
      return {
        models: [this.model],
        default: this.model,
        error: 'RAG models unavailable',
      };
    }
  }

  search(query: string, k = 5) {
    return this.post<{
      query: string;
      count: number;
      results: RagSearchResult[];
    }>('/api/search', { query, k });
  }

  async isHealthy(): Promise<boolean> {
    try {
      const res = await fetch(`${this.baseUrl}/api/health`, {
        signal: AbortSignal.timeout(5000),
      });
      if (!res.ok) return false;
      const data = (await res.json()) as { db_loaded?: boolean };
      return data.db_loaded === true;
    } catch {
      return false;
    }
  }
}
