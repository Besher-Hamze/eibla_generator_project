import * as fs from 'fs';
import * as path from 'path';
import * as XLSX from 'xlsx';
import { ProjectStatus } from '../common/enums';

const COL_TITLE = 'العنوان';
const COL_DESC = 'الوصف';
const COL_TECH = 'التقنيات';

export interface ExcelProjectRow {
  title: string;
  description: string;
  technologies: string[];
  status: ProjectStatus;
  maxStudents: number;
  enrolledCount: number;
  aiGenerated: boolean;
}

function cleanCell(value: unknown): string {
  const s = String(value ?? '').trim();
  if (!s || s.toLowerCase() === 'nan') return '';
  return s;
}

function parseTechnologies(raw: string): string[] {
  if (!raw) return [];
  return raw
    .split(/[,،;|]/)
    .map((t) => t.trim())
    .filter(Boolean);
}

export function resolveExcelPath(): string {
  const fromEnv = process.env.EXCEL_FILE;
  if (fromEnv && fs.existsSync(fromEnv)) return fromEnv;

  const candidates = [
    path.join(process.cwd(), 'projects.xlsx'),
    path.join(process.cwd(), '..', 'projects.xlsx'),
    path.join(process.cwd(), 'data', 'projects.xlsx'),
  ];

  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) return candidate;
  }

  throw new Error(
    'projects.xlsx not found. Place it in project root or set EXCEL_FILE env var.',
  );
}

export function loadProjectsFromExcel(
  excelPath?: string,
  status: ProjectStatus = ProjectStatus.COMPLETED,
): ExcelProjectRow[] {
  const filePath = excelPath ?? resolveExcelPath();
  const workbook = XLSX.readFile(filePath);
  const sheet = workbook.Sheets[workbook.SheetNames[0]];
  const rows = XLSX.utils.sheet_to_json<Record<string, unknown>>(sheet);

  const projects: ExcelProjectRow[] = [];

  for (const row of rows) {
    const title = cleanCell(row[COL_TITLE]);
    if (!title) continue;

    const description = cleanCell(row[COL_DESC]);
    const technologies = parseTechnologies(cleanCell(row[COL_TECH]));

    projects.push({
      title,
      description: description || '—',
      technologies,
      status,
      maxStudents: 3,
      enrolledCount: status === ProjectStatus.COMPLETED ? 3 : 0,
      aiGenerated: false,
    });
  }

  return projects;
}
