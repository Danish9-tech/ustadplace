import test from 'node:test';
import assert from 'node:assert/strict';
import {
  buildStorageObjectPath,
  hasDangerousExtension,
  isSafeDirectMediaUrl,
  parseStorageRef,
  sniffMediaMagicBytes,
  toStorageRef,
} from './storage';

test('hasDangerousExtension blocks double-extension and executable filenames', () => {
  assert.equal(hasDangerousExtension('cnic.jpg.exe'), true);
  assert.equal(hasDangerousExtension('invoice.pdf.bat'), true);
  assert.equal(hasDangerousExtension('avatar.svg'), true);
  assert.equal(hasDangerousExtension('shell.php'), true);
  assert.equal(hasDangerousExtension('xss.html'), true);

  assert.equal(hasDangerousExtension('cnic-front.jpg'), false);
  assert.equal(hasDangerousExtension('photo.1.png'), false);
  assert.equal(hasDangerousExtension('repair.webp'), false);
  assert.equal(hasDangerousExtension('voice.webm'), false);
});

test('sniffMediaMagicBytes detects real image/audio headers and rejects spoofed executables', () => {
  // JPEG
  assert.deepEqual(
    sniffMediaMagicBytes(new Uint8Array([0xff, 0xd8, 0xff, 0xe0])),
    { mime: 'image/jpeg', ext: 'jpg', kind: 'image' }
  );
  // PNG
  assert.deepEqual(
    sniffMediaMagicBytes(
      new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])
    ),
    { mime: 'image/png', ext: 'png', kind: 'image' }
  );
  // WebP
  assert.deepEqual(
    sniffMediaMagicBytes(
      new Uint8Array([
        0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x57, 0x45, 0x42, 0x50,
      ])
    ),
    { mime: 'image/webp', ext: 'webp', kind: 'image' }
  );
  // WebM audio
  assert.deepEqual(
    sniffMediaMagicBytes(new Uint8Array([0x1a, 0x45, 0xdf, 0xa3])),
    { mime: 'audio/webm', ext: 'webm', kind: 'audio' }
  );
  // Windows PE executable (MZ) spoofed as .jpg
  assert.equal(
    sniffMediaMagicBytes(new Uint8Array([0x4d, 0x5a, 0x90, 0x00])),
    null
  );
  // SVG text spoofed as image
  assert.equal(
    sniffMediaMagicBytes(new TextEncoder().encode('<svg xmlns="...">')),
    null
  );
});

test('storage reference builders and parsers reject traversal and unknown buckets', () => {
  const userId = '550e8400-e29b-41d4-a716-446655440000';
  const objPath = buildStorageObjectPath(userId, 'jpg');
  assert.ok(objPath.startsWith(`${userId}/`));
  assert.ok(objPath.endsWith('.jpg'));

  const ref = toStorageRef('kyc-documents', objPath);
  assert.deepEqual(parseStorageRef(ref), {
    bucket: 'kyc-documents',
    path: objPath,
  });

  assert.equal(parseStorageRef('storage://kyc-documents/../secret.txt'), null);
  assert.equal(parseStorageRef('storage://unknown-bucket/a/b.jpg'), null);
  assert.equal(parseStorageRef('https://example.com/a.jpg'), null);

  assert.equal(isSafeDirectMediaUrl('https://cdn.example.com/a.jpg'), true);
  assert.equal(isSafeDirectMediaUrl('data:image/png;base64,AAA'), true);
  assert.equal(isSafeDirectMediaUrl('javascript:alert(1)'), false);
  assert.equal(isSafeDirectMediaUrl('data:text/html,<script>1</script>'), false);
});
