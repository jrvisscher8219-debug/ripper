import { spawn } from 'node:child_process';
import path from 'node:path';
import { randomUUID } from 'node:crypto';
import fs from 'node:fs/promises';
import type { RequestHandler } from './$types';
import { existsSync } from 'node:fs';

export const POST: RequestHandler = async ({ request }) => {
  // Debug
  const cmds = spawn('sh', ['-c', 'pwd && ls']);

  cmds.stdout.on('data', (data) => {
    console.log(`stdout: ${data}`);
  });

  cmds.stderr.on('data', (data) => {
    console.error(`stderr: ${data}`);
  });

  cmds.on('close', (code) => {
    console.log(`child process exited with code ${code}`);
  });


  const data = await request.formData();
  const url = data.get('url')?.toString();
  const name = "output";

  if (!url || !name) {
    return new Response('Missing parameters', { status: 400 });
  }

  const uuid = randomUUID();
  const outputDir = path.resolve('outputs', uuid);
  if (!existsSync(outputDir)) await fs.mkdir(outputDir, { recursive: true });

  const scriptPath = path.resolve('/app/scripts/getpublitas.sh');
  const args = [url, outputDir];

  let controllerClosed = false;

  const stream = new ReadableStream({
    async start(controller) {
      const encoder = new TextEncoder();
      const child = spawn(scriptPath, args);

      const safeEnqueue = (chunk: string) => {
        if (!controllerClosed) controller.enqueue(encoder.encode(chunk));
      };

      child.stdout.on('data', (chunk) => safeEnqueue(chunk.toString()));
      child.stderr.on('data', (chunk) => safeEnqueue(chunk.toString()));

      child.on('close', (code) => {
        safeEnqueue(`\nProcess exited with code ${code}\n`);

        if (code === 0) {
          try {
            const finalLine = JSON.stringify({
              success: true,
              download: `/api/download/${uuid}`
            }) + '\n';
            safeEnqueue(finalLine);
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
