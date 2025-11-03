import { spawn } from 'node:child_process';
import path from 'node:path';
import { randomUUID } from 'node:crypto';
import fs from 'node:fs/promises';
import type { RequestHandler } from './$types';
import { existsSync } from 'node:fs';

export const POST: RequestHandler = async ({ request }) => {
  const data = await request.formData();
  const jsonFile = data.get('json')?.toString(); // JSON string of URL
  const url = data.get('url')?.toString(); // optional external JSON URL
  const name = 'output';

  if (!jsonFile && !url) {
    return new Response('Missing JSON data or URL', { status: 400 });
  }

  // Maak unieke output directory
  const uuid = randomUUID();
  const outputDir = path.resolve('outputs', uuid);
  if (!existsSync(outputDir)) await fs.mkdir(outputDir, { recursive: true });

  // Pad naar je scraper script
  const scriptPath = path.resolve('/app/scripts/scraper.sh');
  // JSON-bestand tijdelijk opslaan
  const inputJsonPath = path.resolve(outputDir, 'input.json');

  if (jsonFile) {
    await fs.writeFile(inputJsonPath, jsonFile);
  } else if (url) {
    // Download JSON via curl (optioneel als alleen URL gegeven is)
    const { spawnSync } = await import('node:child_process');
    spawnSync('curl', ['-sL', '-o', inputJsonPath, url]);
  }

  const args = [inputJsonPath, outputDir];

  let controllerClosed = false;

  const stream = new ReadableStream({
    async start(controller) {
      const encoder = new TextEncoder();
      const safeEnqueue = (msg: string) => {
        if (!controllerClosed) controller.enqueue(encoder.encode(msg));
      };

      safeEnqueue(`[Scraper gestart voor job ${uuid}]\n`);

      const child = spawn('bash', [scriptPath, ...args]);

      child.stdout.on('data', (chunk) => safeEnqueue(chunk.toString()));
      child.stderr.on('data', (chunk) => safeEnqueue(chunk.toString()));

      child.on('close', async (code) => {
        safeEnqueue(`\nProcess exited with code ${code}\n`);

        if (code === 0) {
          try {
            // Controleer of output.zip bestaat
            const zipPath = path.resolve(outputDir, 'output.zip');
            const success = existsSync(zipPath);

            const result = {
              success,
              download: success ? `/api/download/${uuid}` : null,
            };

            safeEnqueue(JSON.stringify(result) + '\n');
          } catch (err: any) {
            safeEnqueue(JSON.stringify({ error: err.message }) + '\n');
          }
        }

        if (!controllerClosed) {
          controllerClosed = true;
          controller.close();
        }
      });

      child.on('error', (err) => {
        if (!controllerClosed) {
          controllerClosed = true;
          controller.error(err);
        }
      });
    }
  });

  return new Response(stream, {
    headers: { 'Content-Type': 'text/plain; charset=utf-8' }
  });
};
