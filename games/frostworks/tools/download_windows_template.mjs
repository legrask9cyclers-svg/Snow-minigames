// Godot 4.7 supports selecting only the necessary platform template. Retrieve
// the one release entry from the official TPZ using its ZIP central directory.
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, unlinkSync } from 'node:fs';
import { resolve, join } from 'node:path';
import { inflateRawSync, crc32 } from 'node:zlib';

const templateDir = resolve(process.argv[2]);
mkdirSync(templateDir, { recursive: true });
const archive = 'https://godot-releases.nbg1.your-objectstorage.com/4.7-stable/Godot_v4.7-stable_export_templates.tpz';
const length = 1_279_207_690; // official mirror content length
const scratch = join(templateDir, '.official-template-range');

function fetchBytes(begin, end) {
  const status = execFileSync('curl.exe', [
    '--silent', '--show-error', '--fail', '--location', '--range', `${begin}-${end}`,
    '--max-time', '240', '--output', scratch, '--write-out', '%{http_code}', archive,
  ], { encoding: 'utf8' }).trim();
  const data = readFileSync(scratch);
  if (status !== '206' || data.length !== end - begin + 1) {
    throw new Error(`Official mirror returned HTTP ${status}, ${data.length} bytes for ${begin}–${end}`);
  }
  unlinkSync(scratch);
  return data;
}

const tailStart = length - 1024 * 128;
const tail = fetchBytes(tailStart, length - 1);
const signature = Buffer.alloc(4);
signature.writeUInt32LE(0x06054b50);
const endOfDirectory = tail.lastIndexOf(signature);
if (endOfDirectory < 0) throw new Error('End of central directory not found');
const directoryLength = tail.readUInt32LE(endOfDirectory + 12);
const directoryOffset = tail.readUInt32LE(endOfDirectory + 16);
const directory = directoryOffset >= tailStart
  ? tail.subarray(directoryOffset - tailStart, directoryOffset - tailStart + directoryLength)
  : fetchBytes(directoryOffset, directoryOffset + directoryLength - 1);

let entry;
for (let cursor = 0; cursor < directory.length;) {
  if (directory.readUInt32LE(cursor) !== 0x02014b50) throw new Error('Unexpected ZIP directory record');
  const nameLength = directory.readUInt16LE(cursor + 28);
  const extraLength = directory.readUInt16LE(cursor + 30);
  const commentLength = directory.readUInt16LE(cursor + 32);
  const name = directory.toString('utf8', cursor + 46, cursor + 46 + nameLength);
  if (name.endsWith('/windows_release_x86_64.exe')) {
    entry = {
      name,
      method: directory.readUInt16LE(cursor + 10),
      crc: directory.readUInt32LE(cursor + 16),
      compressed: directory.readUInt32LE(cursor + 20),
      uncompressed: directory.readUInt32LE(cursor + 24),
      offset: directory.readUInt32LE(cursor + 42),
    };
    break;
  }
  cursor += 46 + nameLength + extraLength + commentLength;
}
if (!entry) throw new Error('Windows x86-64 release template is absent');
console.log(`Retrieving ${entry.name}: ${entry.compressed} compressed bytes`);
const localHeader = fetchBytes(entry.offset, entry.offset + 29);
if (localHeader.readUInt32LE(0) !== 0x04034b50) throw new Error('Invalid ZIP entry header');
const dataOffset = entry.offset + 30 + localHeader.readUInt16LE(26) + localHeader.readUInt16LE(28);
const compressed = fetchBytes(dataOffset, dataOffset + entry.compressed - 1);
const binary = entry.method === 8 ? inflateRawSync(compressed) : compressed;
if (![0, 8].includes(entry.method) || binary.length !== entry.uncompressed || crc32(binary) !== entry.crc) {
  throw new Error('Windows template ZIP integrity check failed');
}
const destination = join(templateDir, 'windows_release_x86_64.exe');
writeFileSync(destination, binary);
writeFileSync(join(templateDir, 'version.txt'), '4.7.stable\n');
console.log(`Verified CRC and extracted ${binary.length} bytes to ${destination}`);
