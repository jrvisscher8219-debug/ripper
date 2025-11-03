import path from 'node:path';
import { existsSync, createReadStream } from 'node:fs';
import fs from 'node:fs/promises';
import { Readable } from 'node:stream';
import type { RequestHandler } from '../$types';

export const GET: RequestHandler = async ({ params }) => {
  const { uuid } = params as { uuid: string };
  console.log('Requested download for uuid:', uuid);

  const outputDir = path.resolve('outputs', uuid);
  console.log('Resolved outputDir:', outputDir);

  try {
    const files = await fs.readdir(outputDir);
    console.log(files);
    const zipFile = files.find(f => f.endsWith('.zip'));
    console.log(zipFile);

    if (!zipFile) {
      console.log("404 Zipfile");
      return new Response('File not found', { status: 404 });
    }

    const filePath = path.resolve(outputDir, zipFile);
    if (!existsSync(filePath)) {
      console.log("404 file not found")
      return new Response('File not found', { status: 404 });
    }

    const stream = createReadStream(filePath);
    const webStream = Readable.toWeb(stream);

    // Cast to BodyInit to satisfy TypeScript's DOM ReadableStream typing
    return new Response(webStream as unknown as BodyInit, {
      headers: {
        'Content-Type': 'application/zip',
        'Content-Disposition': `attachment; filename="${zipFile}"`,
      }
    });
  } catch (err) {
    return new Response('Invalid download ID', { status: 404 });
  }
};
