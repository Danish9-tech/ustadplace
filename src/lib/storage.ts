import { useEffect, useState } from 'react';
import { supabase } from './supabase';
import { isUuid } from './supabaseMarketplace';

export type UstadStorageBucket = 'kyc-documents' | 'job-media';

const STORAGE_REF_PREFIX = 'storage://';

const DANGEROUS_EXTENSIONS = new Set([
  'exe',
  'msi',
  'bat',
  'cmd',
  'ps1',
  'sh',
  'bash',
  'php',
  'phtml',
  'js',
  'mjs',
  'cjs',
  'html',
  'htm',
  'svg',
  'jar',
  'scr',
  'vbs',
  'com',
  'cpl',
  'dll',
  'apk',
]);

export function hasDangerousExtension(filename: string): boolean {
  if (!filename || typeof filename !== 'string') return false;
  const base = filename.trim().split(/[/\\]/).pop() || '';
  const parts = base.toLowerCase().split('.').filter(Boolean);
  if (parts.length <= 1) return false;
  // Inspect every extension segment after the base name to block double-extension tricks (e.g. photo.jpg.exe)
  for (let i = 1; i < parts.length; i++) {
    if (DANGEROUS_EXTENSIONS.has(parts[i])) {
      return true;
    }
  }
  return false;
}

export interface DetectedMediaType {
  mime: string;
  ext: string;
  kind: 'image' | 'audio';
}

export function sniffMediaMagicBytes(
  bytes: Uint8Array
): DetectedMediaType | null {
  if (!bytes || bytes.length < 4) return null;

  // JPEG: FF D8 FF
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return { mime: 'image/jpeg', ext: 'jpg', kind: 'image' };
  }

  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return { mime: 'image/png', ext: 'png', kind: 'image' };
  }

  // RIFF container: WEBP or WAVE
  if (
    bytes.length >= 12 &&
    bytes[0] === 0x52 &&
    bytes[1] === 0x49 &&
    bytes[2] === 0x46 &&
    bytes[3] === 0x46
  ) {
    const tag = String.fromCharCode(bytes[8], bytes[9], bytes[10], bytes[11]);
    if (tag === 'WEBP') {
      return { mime: 'image/webp', ext: 'webp', kind: 'image' };
    }
    if (tag === 'WAVE') {
      return { mime: 'audio/wav', ext: 'wav', kind: 'audio' };
    }
  }

  // WebM / EBML: 1A 45 DF A3
  if (
    bytes[0] === 0x1a &&
    bytes[1] === 0x45 &&
    bytes[2] === 0xdf &&
    bytes[3] === 0xa3
  ) {
    return { mime: 'audio/webm', ext: 'webm', kind: 'audio' };
  }

  // OGG: OggS
  if (
    bytes[0] === 0x4f &&
    bytes[1] === 0x67 &&
    bytes[2] === 0x67 &&
    bytes[3] === 0x53
  ) {
    return { mime: 'audio/ogg', ext: 'ogg', kind: 'audio' };
  }

  // MP3: ID3 or frame sync
  if (
    (bytes[0] === 0x49 && bytes[1] === 0x44 && bytes[2] === 0x33) ||
    (bytes[0] === 0xff && (bytes[1] & 0xe0) === 0xe0)
  ) {
    return { mime: 'audio/mpeg', ext: 'mp3', kind: 'audio' };
  }

  // MP4 / M4A: ....ftyp
  if (
    bytes.length >= 8 &&
    bytes[4] === 0x66 &&
    bytes[5] === 0x74 &&
    bytes[6] === 0x79 &&
    bytes[7] === 0x70
  ) {
    return { mime: 'audio/mp4', ext: 'm4a', kind: 'audio' };
  }

  return null;
}

export function buildStorageObjectPath(userId: string, ext: string): string {
  const randomName =
    typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function'
      ? crypto.randomUUID()
      : `${Date.now()}-${Math.random().toString(16).slice(2)}`;
  const cleanExt = ext.replace(/[^a-z0-9]/gi, '').toLowerCase() || 'bin';
  return `${userId}/${randomName}.${cleanExt}`;
}

export function toStorageRef(
  bucket: UstadStorageBucket,
  objectPath: string
): string {
  return `${STORAGE_REF_PREFIX}${bucket}/${objectPath.replace(/^\/+/, '')}`;
}

export function parseStorageRef(
  value?: string | null
): { bucket: UstadStorageBucket; path: string } | null {
  if (!value || typeof value !== 'string') return null;
  if (!value.startsWith(STORAGE_REF_PREFIX)) return null;
  const rest = value.slice(STORAGE_REF_PREFIX.length);
  const slashIdx = rest.indexOf('/');
  if (slashIdx <= 0) return null;
  const bucket = rest.slice(0, slashIdx);
  const objectPath = rest.slice(slashIdx + 1);
  if (
    (bucket !== 'kyc-documents' && bucket !== 'job-media') ||
    !objectPath ||
    objectPath.includes('..')
  ) {
    return null;
  }
  return { bucket, path: objectPath };
}

export function isSafeDirectMediaUrl(value?: string | null): boolean {
  if (!value || typeof value !== 'string') return false;
  const trimmed = value.trim();
  return (
    trimmed.startsWith('https://') ||
    trimmed.startsWith('http://') ||
    trimmed.startsWith('/src/assets/') ||
    trimmed.startsWith('/assets/') ||
    trimmed.startsWith('data:image/') ||
    trimmed.startsWith('data:audio/') ||
    trimmed.startsWith('blob:')
  );
}

const signedUrlCache = new Map<string, { url: string; expiresAt: number }>();

export async function resolveStorageMediaUrl(
  value?: string | null
): Promise<string> {
  if (!value) return '';
  const parsed = parseStorageRef(value);
  if (!parsed) {
    return isSafeDirectMediaUrl(value) ? value : '';
  }

  const cached = signedUrlCache.get(value);
  if (cached && cached.expiresAt > Date.now() + 60_000) {
    return cached.url;
  }

  if (!supabase) return '';

  const { data, error } = await supabase.storage
    .from(parsed.bucket)
    .createSignedUrl(parsed.path, 3600);

  if (error || !data?.signedUrl) {
    return '';
  }

  signedUrlCache.set(value, {
    url: data.signedUrl,
    expiresAt: Date.now() + 45 * 60_000,
  });
  return data.signedUrl;
}

export function useResolvedMediaUrl(src?: string | null): {
  url: string;
  resolving: boolean;
} {
  const isStorage = Boolean(parseStorageRef(src));
  const [url, setUrl] = useState<string>(() =>
    !isStorage && isSafeDirectMediaUrl(src) ? src! : ''
  );
  const [resolving, setResolving] = useState<boolean>(isStorage);

  useEffect(() => {
    if (!src) {
      setUrl('');
      setResolving(false);
      return;
    }

    if (!parseStorageRef(src)) {
      setUrl(isSafeDirectMediaUrl(src) ? src : '');
      setResolving(false);
      return;
    }

    let active = true;
    setResolving(true);
    void resolveStorageMediaUrl(src).then((resolved) => {
      if (!active) return;
      setUrl(resolved);
      setResolving(false);
    });

    return () => {
      active = false;
    };
  }, [src]);

  return { url, resolving };
}

async function readHeadBytes(blob: Blob, count = 16): Promise<Uint8Array> {
  const slice = blob.slice(0, count);
  const buf = await slice.arrayBuffer();
  return new Uint8Array(buf);
}

function blobToDataUrl(blob: Blob): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onloadend = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(new Error('Unable to read file preview.'));
    reader.readAsDataURL(blob);
  });
}

export interface UploadMediaResult {
  ok: boolean;
  ref?: string;
  previewUrl?: string;
  error?: string;
}

export async function validateAndUploadImage(params: {
  file: File;
  bucket: UstadStorageBucket;
  userId?: string;
  maxSizeMb?: number;
}): Promise<UploadMediaResult> {
  const { file, bucket, userId, maxSizeMb = 8 } = params;

  if (!file) {
    return { ok: false, error: 'No image file selected.' };
  }
  if (hasDangerousExtension(file.name)) {
    return {
      ok: false,
      error:
        'Blocked potentially unsafe filename extension. Upload a clean JPG, PNG, or WebP image.',
    };
  }
  if (file.size <= 0 || file.size > maxSizeMb * 1024 * 1024) {
    return {
      ok: false,
      error: `Image must be smaller than ${maxSizeMb} MB.`,
    };
  }

  const head = await readHeadBytes(file, 16);
  const detected = sniffMediaMagicBytes(head);
  if (!detected || detected.kind !== 'image') {
    return {
      ok: false,
      error:
        'File contents do not match a valid JPG, PNG, or WebP image signature.',
    };
  }

  const previewUrl = await blobToDataUrl(file);

  if (supabase && isUuid(userId)) {
    const objectPath = buildStorageObjectPath(userId, detected.ext);
    const { error } = await supabase.storage
      .from(bucket)
      .upload(objectPath, file, {
        contentType: detected.mime,
        upsert: false,
      });

    if (error) {
      return {
        ok: false,
        error: `Storage upload failed: ${error.message}`,
      };
    }

    return {
      ok: true,
      ref: toStorageRef(bucket, objectPath),
      previewUrl,
    };
  }

  return {
    ok: true,
    ref: previewUrl,
    previewUrl,
  };
}

export async function validateAndUploadVoiceNote(params: {
  blob: Blob;
  userId?: string;
  maxSizeMb?: number;
}): Promise<UploadMediaResult> {
  const { blob, userId, maxSizeMb = 10 } = params;
  if (!blob || blob.size <= 0) {
    return { ok: false, error: 'Recorded audio clip is empty.' };
  }
  if (blob.size > maxSizeMb * 1024 * 1024) {
    return {
      ok: false,
      error: `Voice note must be smaller than ${maxSizeMb} MB.`,
    };
  }

  const head = await readHeadBytes(blob, 16);
  const detected = sniffMediaMagicBytes(head);
  if (!detected || detected.kind !== 'audio') {
    return {
      ok: false,
      error: 'Audio clip format could not be verified.',
    };
  }

  const previewUrl = await blobToDataUrl(blob);

  if (supabase && isUuid(userId)) {
    const objectPath = buildStorageObjectPath(userId, detected.ext);
    const { error } = await supabase.storage
      .from('job-media')
      .upload(objectPath, blob, {
        contentType: detected.mime,
        upsert: false,
      });

    if (error) {
      return {
        ok: false,
        error: `Voice note upload failed: ${error.message}`,
      };
    }

    return {
      ok: true,
      ref: toStorageRef('job-media', objectPath),
      previewUrl,
    };
  }

  return {
    ok: true,
    ref: previewUrl,
    previewUrl,
  };
}
