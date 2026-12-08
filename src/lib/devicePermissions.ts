import type { KarachiNeighborhood, Language } from '../types';
import { haversineDistanceKm } from './domain';
import { KARACHI_NEIGHBORHOODS } from './i18n';

export interface GpsLocationResult {
  ok: boolean;
  lat?: number;
  lng?: number;
  nearestNeighborhood?: KarachiNeighborhood;
  distanceKm?: number;
  error?: string;
}

export function findNearestKarachiNeighborhood(
  lat: number,
  lng: number
): { neighborhood: KarachiNeighborhood; distanceKm: number } {
  let best = KARACHI_NEIGHBORHOODS[0];
  let bestDist = haversineDistanceKm(lat, lng, best.lat, best.lng);

  for (let i = 1; i < KARACHI_NEIGHBORHOODS.length; i++) {
    const candidate = KARACHI_NEIGHBORHOODS[i];
    const dist = haversineDistanceKm(lat, lng, candidate.lat, candidate.lng);
    if (dist < bestDist) {
      best = candidate;
      bestDist = dist;
    }
  }
  return { neighborhood: best, distanceKm: bestDist };
}

export function requestCurrentGpsLocation(
  lang: Language = 'en'
): Promise<GpsLocationResult> {
  return new Promise((resolve) => {
    if (typeof navigator === 'undefined' || !navigator.geolocation) {
      resolve({
        ok: false,
        error:
          lang === 'ur'
            ? 'اس ڈیوائس پر GPS دستیاب نہیں۔ اوپر سے اپنا کراچی علاقہ منتخب کریں۔'
            : 'GPS is unavailable on this device. Select your Karachi neighborhood from the list.',
      });
      return;
    }

    try {
      const handleSuccess = (pos: GeolocationPosition) => {
        const lat = pos.coords.latitude;
        const lng = pos.coords.longitude;
        const { neighborhood, distanceKm } = findNearestKarachiNeighborhood(
          lat,
          lng
        );
        resolve({
          ok: true,
          lat,
          lng,
          nearestNeighborhood: neighborhood,
          distanceKm,
        });
      };

      const handleFinalError = (err: GeolocationPositionError) => {
        if (err.code === err.PERMISSION_DENIED) {
          resolve({
            ok: false,
            error:
              lang === 'ur'
                ? 'لوکیشن کی اجازت نہیں ملی۔ دستی طور پر اپنا علاقہ منتخب کریں۔'
                : 'Location permission was denied. Using your selected Karachi neighborhood instead.',
          });
          return;
        }
        if (err.code === err.TIMEOUT) {
          resolve({
            ok: false,
            error:
              lang === 'ur'
                ? 'GPS سگنل میں تاخیر ہو رہی ہے۔ فہرست سے علاقہ منتخب کریں۔'
                : 'GPS signal timed out. Select your Karachi neighborhood manually.',
          });
          return;
        }
        resolve({
          ok: false,
          error:
            lang === 'ur'
              ? 'موجودہ لوکیشن معلوم نہیں ہو سکی۔ براؤزر یا ونڈوز لوکیشن آن کریں۔'
              : 'Unable to determine GPS location on this browser. Check Windows Location / browser permissions.',
        });
      };

      navigator.geolocation.getCurrentPosition(
        handleSuccess,
        (err) => {
          if (err.code === err.PERMISSION_DENIED) {
            handleFinalError(err);
            return;
          }
          // Desktop browsers (e.g. Edge/Windows without hardware GPS) often fail
          // highAccuracy=true with POSITION_UNAVAILABLE; retry with Wi-Fi/network mode.
          navigator.geolocation.getCurrentPosition(
            handleSuccess,
            handleFinalError,
            {
              enableHighAccuracy: false,
              timeout: 8000,
              maximumAge: 180000,
            }
          );
        },
        {
          enableHighAccuracy: true,
          timeout: 5000,
          maximumAge: 60000,
        }
      );
    } catch {
      resolve({
        ok: false,
        error:
          lang === 'ur'
            ? 'GPS تک رسائی ممکن نہیں۔ فہرست سے علاقہ منتخب کریں۔'
            : 'Unable to access GPS in this context. Choose your Karachi area manually.',
      });
    }
  });
}

const PREFERRED_AUDIO_MIMES = [
  'audio/webm;codecs=opus',
  'audio/webm',
  'audio/mp4',
  'audio/aac',
  'audio/ogg;codecs=opus',
];

export function pickSupportedAudioMimeType(): string {
  if (typeof MediaRecorder === 'undefined' || typeof MediaRecorder.isTypeSupported !== 'function') {
    return '';
  }
  for (const mime of PREFERRED_AUDIO_MIMES) {
    try {
      if (MediaRecorder.isTypeSupported(mime)) {
        return mime;
      }
    } catch {
      // ignore browser quirks on unsupported codec strings
    }
  }
  return '';
}

export async function requestMicrophoneStream(
  lang: Language = 'en'
): Promise<{ stream?: MediaStream; error?: string }> {
  if (
    typeof navigator === 'undefined' ||
    !navigator.mediaDevices ||
    typeof navigator.mediaDevices.getUserMedia !== 'function' ||
    typeof MediaRecorder === 'undefined'
  ) {
    return {
      error:
        lang === 'ur'
          ? 'اس ڈیوائس یا براؤزر میں مائیکروفون ریکارڈنگ دستیاب نہیں۔ نیچے مسئلہ لکھیں۔'
          : 'Microphone recording is not supported in this WebView/browser. Type your problem below instead.',
    };
  }

  try {
    const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
    return { stream };
  } catch (err: unknown) {
    const name = err instanceof Error ? err.name : '';
    if (name === 'NotAllowedError' || name === 'PermissionDeniedError') {
      return {
        error:
          lang === 'ur'
            ? 'مائیکروفون کی اجازت مسترد کر دی گئی۔ فون سیٹنگز سے اجازت دیں یا نیچے مسئلہ لکھیں۔'
            : 'Microphone permission was denied. Allow microphone access in device settings, or type your issue below.',
      };
    }
    if (name === 'NotFoundError' || name === 'DevicesNotFoundError') {
      return {
        error:
          lang === 'ur'
            ? 'کوئی مائیکروفون نہیں ملا۔ نیچے مسئلہ لکھ کر AI سے ریٹ نکالیں۔'
            : 'No microphone was detected on this device. You can describe the problem in text below.',
      };
    }
    return {
      error:
        lang === 'ur'
          ? 'وائس ریکارڈر شروع نہیں ہو سکا۔ نیچے مسئلہ لکھیں۔'
          : 'Could not start voice recording. Describe your repair problem in the text box below.',
    };
  }
}

export async function requestCameraStream(
  facingMode: 'user' | 'environment' = 'user',
  lang: Language = 'en'
): Promise<{ stream?: MediaStream; error?: string }> {
  if (
    typeof navigator === 'undefined' ||
    !navigator.mediaDevices ||
    typeof navigator.mediaDevices.getUserMedia !== 'function'
  ) {
    return {
      error:
        lang === 'ur'
          ? 'اس براؤزر یا ڈیوائس میں لائیو کیمرہ دستیاب نہیں ہے۔'
          : 'Live camera capture is not supported in this browser/device.',
    };
  }

  try {
    const stream = await navigator.mediaDevices.getUserMedia({
      video: {
        facingMode,
        width: { ideal: 1280 },
        height: { ideal: 960 },
      },
      audio: false,
    });
    return { stream };
  } catch (err: unknown) {
    const name = err instanceof Error ? err.name : '';
    if (name === 'NotAllowedError' || name === 'PermissionDeniedError') {
      return {
        error:
          lang === 'ur'
            ? 'کیمرے کی اجازت مسترد کر دی گئی۔ براؤزر سیٹنگز میں کیمرہ آن کریں۔'
            : 'Camera permission was denied. Allow camera access in your browser address bar settings and try again.',
      };
    }
    if (name === 'NotFoundError' || name === 'DevicesNotFoundError') {
      return {
        error:
          lang === 'ur'
            ? 'اس ڈیوائس پر کوئی کیمرہ نہیں ملا۔'
            : 'No camera hardware was detected on this device.',
      };
    }
    return {
      error:
        lang === 'ur'
          ? 'کیمرہ شروع نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔'
          : 'Could not open live camera. Close other apps using the webcam and retry.',
    };
  }
}

export function watchTechnicianGps(options: {
  onUpdate: (coords: { lat: number; lng: number; accuracyMeters: number }) => void;
  onError?: (message: string) => void;
  minIntervalMs?: number;
  lang?: Language;
}): () => void {
  const { onUpdate, onError, minIntervalMs = 4500, lang = 'en' } = options;

  if (typeof navigator === 'undefined' || !navigator.geolocation) {
    onError?.(
      lang === 'ur'
        ? 'اس ڈیوائس پر لائیو GPS دستیاب نہیں ہے۔'
        : 'Live GPS tracking is not supported on this device/browser.'
    );
    return () => {};
  }

  let lastSentAt = 0;
  let lastLat = 0;
  let lastLng = 0;

  const watchId = navigator.geolocation.watchPosition(
    (pos) => {
      const now = Date.now();
      const lat = Number(pos.coords.latitude.toFixed(6));
      const lng = Number(pos.coords.longitude.toFixed(6));
      const movedKm =
        lastSentAt === 0 ? 1 : haversineDistanceKm(lastLat, lastLng, lat, lng);

      if (now - lastSentAt < minIntervalMs && movedKm < 0.015) {
        return;
      }

      lastSentAt = now;
      lastLat = lat;
      lastLng = lng;
      onUpdate({
        lat,
        lng,
        accuracyMeters: Math.round(pos.coords.accuracy || 0),
      });
    },
    (err) => {
      if (err.code === err.PERMISSION_DENIED) {
        onError?.(
          lang === 'ur'
            ? 'لائیو لوکیشن شیئر کرنے کے لیے براؤزر میں Location کی اجازت آن کریں۔'
            : 'Allow browser location permission to stream live GPS to the customer.'
        );
      } else {
        onError?.(
          lang === 'ur'
            ? 'لائیو GPS سگنل کمزور ہے — دوبارہ کوشش ہو رہی ہے۔'
            : 'Waiting for stronger GPS signal...'
        );
      }
    },
    {
      enableHighAccuracy: true,
      maximumAge: 4000,
      timeout: 12000,
    }
  );

  return () => {
    try {
      navigator.geolocation.clearWatch(watchId);
    } catch {
      // ignore cleanup issues
    }
  };
}

export function readImageFileSafely(
  file: File,
  options: { maxSizeMb?: number; lang?: Language } = {}
): Promise<{ dataUrl?: string; error?: string }> {
  const maxSizeMb = options.maxSizeMb ?? 8;
  const lang = options.lang ?? 'en';

  return new Promise((resolve) => {
    if (!file || !file.type.startsWith('image/')) {
      resolve({
        error:
          lang === 'ur'
            ? 'براہ کرم صرف تصویر (JPG/PNG) منتخب کریں۔'
            : 'Please choose a valid image file (JPG, PNG, or WebP).',
      });
      return;
    }

    if (file.size > maxSizeMb * 1024 * 1024) {
      resolve({
        error:
          lang === 'ur'
            ? `تصویر کا سائز ${maxSizeMb}MB سے کم ہونا چاہیے۔`
            : `Image must be smaller than ${maxSizeMb} MB for fast mobile upload.`,
      });
      return;
    }

    try {
      const reader = new FileReader();
      reader.onloadend = () => {
        const result = typeof reader.result === 'string' ? reader.result : '';
        if (!result.startsWith('data:image/')) {
          resolve({
            error:
              lang === 'ur'
                ? 'تصویر پڑھنے میں مسئلہ آیا۔ دوبارہ کوشش کریں۔'
                : 'Could not read image preview. Please try another photo.',
          });
          return;
        }
        resolve({ dataUrl: result });
      };
      reader.onerror = () => {
        resolve({
          error:
            lang === 'ur'
              ? 'فوٹو تک رسائی نہیں ملی۔ کیمرہ یا گیلری کی اجازت چیک کریں۔'
              : 'Unable to read photo. Check camera/gallery storage permissions on your device.',
        });
      };
      reader.readAsDataURL(file);
    } catch {
      resolve({
        error:
          lang === 'ur'
            ? 'تصویر اپ لوڈ کرنے میں خرابی آئی۔'
            : 'Failed to load photo safely on this device.',
      });
    }
  });
}
