// Serve the portable static Godot build solely on this machine for review.
// A production static web host can serve the same web-release directory.
import { createServer } from 'node:http';
import { createReadStream, statSync } from 'node:fs';
import { extname, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const defaultRoot = fileURLToPath(new URL('../web-release/', import.meta.url));
const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
};

export function webServer(root = defaultRoot) {
  return createServer((request, response) => {
    try {
      const url = new URL(request.url || '/', 'http://127.0.0.1');
      const name = decodeURIComponent(url.pathname === '/' ? '/index.html' : url.pathname).replace(/^\//, '');
      const file = resolve(root, name);
      if (file !== resolve(root) && !file.startsWith(resolve(root) + sep)) {
        response.writeHead(403).end();
        return;
      }
      const info = statSync(file);
      if (!info.isFile()) { response.writeHead(404).end(); return; }
      response.writeHead(200, {
        'Content-Type': types[extname(file)] || 'application/octet-stream',
        'Content-Length': info.size,
        'Cache-Control': 'no-store',
      });
      if (request.method === 'HEAD') response.end();
      else createReadStream(file).pipe(response);
    } catch {
      response.writeHead(404).end();
    }
  });
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  const port = Number(process.argv[2] || 8087);
  webServer().listen(port, '127.0.0.1', () => console.log(`Frostworks: http://127.0.0.1:${port}/`));
}
