import type { Hono } from 'hono';

export const MM = 72 / 25.4;

export interface PdfContext {
  doc: any;
  margin: number;
  pageWidth: number;
  pageHeight: number;
  contentWidth: number;
  bottomLimit: number;
  fontsDir: string;
  ensureSpace(needed: number): void;
}

export interface GeneratorSection {
  title: string;
  render(ctx: PdfContext): void;
}

export interface GeneratorDefinition {
  id: string;
  generate(body: any, settings: Record<string, any>): Promise<GeneratorSection> | GeneratorSection;
  routes?(app: Hono): void;
}
