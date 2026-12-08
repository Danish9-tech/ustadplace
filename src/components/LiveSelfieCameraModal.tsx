import React, { useCallback, useEffect, useRef, useState } from 'react';
import { Camera, Check, RefreshCw, Upload, X } from 'lucide-react';
import type { Language } from '../types';
import { requestCameraStream } from '../lib/devicePermissions';

interface LiveSelfieCameraModalProps {
  isOpen: boolean;
  lang: Language;
  onClose: () => void;
  onCaptureFile: (file: File) => void;
  onFallbackUpload?: (e: React.ChangeEvent<HTMLInputElement>) => void;
}

/** In-browser WebRTC live selfie capture modal with retake preview and clean stream teardown. */
export function LiveSelfieCameraModal({
  isOpen,
  lang,
  onClose,
  onCaptureFile,
  onFallbackUpload,
}: LiveSelfieCameraModalProps) {
  const videoRef = useRef<HTMLVideoElement | null>(null);
  const streamRef = useRef<MediaStream | null>(null);

  const [loading, setLoading] = useState(false);
  const [cameraError, setCameraError] = useState<string | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const [capturedBlob, setCapturedBlob] = useState<Blob | null>(null);

  const stopStream = useCallback(() => {
    if (streamRef.current) {
      streamRef.current.getTracks().forEach((track) => track.stop());
      streamRef.current = null;
    }
    if (videoRef.current) {
      videoRef.current.srcObject = null;
    }
  }, []);

  const startCamera = useCallback(async () => {
    stopStream();
    setLoading(true);
    setCameraError(null);
    setPreviewUrl((prev) => {
      if (prev) URL.revokeObjectURL(prev);
      return null;
    });
    setCapturedBlob(null);

    const res = await requestCameraStream('user', lang);
    setLoading(false);

    if (!res.stream) {
      setCameraError(res.error || 'Camera unavailable.');
      return;
    }

    streamRef.current = res.stream;
    if (videoRef.current) {
      videoRef.current.srcObject = res.stream;
      await videoRef.current.play().catch(() => {});
    }
  }, [lang, stopStream]);

  useEffect(() => {
    if (!isOpen) {
      stopStream();
      setPreviewUrl((prev) => {
        if (prev) URL.revokeObjectURL(prev);
        return null;
      });
      setCapturedBlob(null);
      return;
    }
    void startCamera();
    return () => stopStream();
  }, [isOpen, startCamera, stopStream]);

  if (!isOpen) return null;

  const handleCaptureFrame = () => {
    const video = videoRef.current;
    if (!video || !video.videoWidth || !video.videoHeight) {
      setCameraError('Camera stream is not ready yet. Wait a second and retry.');
      return;
    }

    const canvas = document.createElement('canvas');
    canvas.width = video.videoWidth;
    canvas.height = video.videoHeight;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    // Mirror horizontally to match the natural front-camera preview
    ctx.translate(canvas.width, 0);
    ctx.scale(-1, 1);
    ctx.drawImage(video, 0, 0, canvas.width, canvas.height);

    canvas.toBlob(
      (blob) => {
        if (!blob) return;
        const url = URL.createObjectURL(blob);
        setCapturedBlob(blob);
        setPreviewUrl(url);
        stopStream();
      },
      'image/jpeg',
      0.92
    );
  };

  const handleConfirmSelfie = () => {
    if (!capturedBlob) return;
    const file = new File([capturedBlob], `live-selfie-${Date.now()}.jpg`, {
      type: 'image/jpeg',
    });
    onCaptureFile(file);
    onClose();
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Live Selfie Camera Capture"
      className="fixed inset-0 z-[650] bg-zinc-950/75 backdrop-blur-md flex items-center justify-center p-4"
    >
      <div className="w-full max-w-md rounded-[32px] liquid-glass-strong p-5 space-y-4">
        <div className="flex items-center justify-between gap-3">
          <div>
            <p className="text-[11px] font-bold uppercase tracking-wider text-emerald-600 dark:text-emerald-400">
              {lang === 'ur' ? 'لائیو کیمرہ تصدیق' : 'Live Identity Selfie'}
            </p>
            <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white">
              {lang === 'ur' ? 'کیمرے کے سامنے دیکھیں' : 'Center Your Face in Frame'}
            </h2>
          </div>
          <button
            type="button"
            aria-label="Close camera"
            onClick={() => {
              stopStream();
              onClose();
            }}
            className="min-w-[42px] min-h-[42px] rounded-full bento-tile flex items-center justify-center text-zinc-700 dark:text-slate-200 cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="relative aspect-[4/3] w-full rounded-2xl overflow-hidden bg-zinc-900 border border-white/10 flex items-center justify-center">
          {previewUrl ? (
            <img
              src={previewUrl}
              alt="Captured selfie preview"
              className="w-full h-full object-cover"
            />
          ) : cameraError ? (
            <div className="p-5 text-center space-y-3">
              <Camera className="w-8 h-8 text-rose-400 mx-auto" />
              <p className="text-xs font-medium text-slate-200 leading-relaxed">
                {cameraError}
              </p>
              <div className="flex flex-wrap justify-center gap-2">
                <button
                  type="button"
                  onClick={() => void startCamera()}
                  className="px-4 py-2 rounded-xl bg-emerald-500 text-[#05140E] text-xs font-extrabold cursor-pointer"
                >
                  Retry Camera
                </button>
                {onFallbackUpload && (
                  <label className="px-4 py-2 rounded-xl bg-white/10 text-white text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer">
                    <Upload className="w-3.5 h-3.5" />
                    <span>Upload Photo</span>
                    <input
                      type="file"
                      accept="image/*"
                      capture="user"
                      onChange={(e) => {
                        onFallbackUpload(e);
                        onClose();
                      }}
                      className="sr-only"
                    />
                  </label>
                )}
              </div>
            </div>
          ) : (
            <>
              <video
                ref={videoRef}
                autoPlay
                playsInline
                muted
                className="w-full h-full object-cover scale-x-[-1]"
              />
              {loading && (
                <div className="absolute inset-0 flex items-center justify-center bg-zinc-950/60 text-xs font-bold text-white">
                  Opening front camera...
                </div>
              )}
              <div
                aria-hidden="true"
                className="pointer-events-none absolute inset-6 rounded-full border-2 border-dashed border-emerald-400/70"
              />
            </>
          )}
        </div>

        {!cameraError && (
          <div className="flex items-center gap-2.5">
            {previewUrl ? (
              <>
                <button
                  type="button"
                  onClick={() => void startCamera()}
                  className="flex-1 min-h-[48px] rounded-2xl bento-tile text-zinc-800 dark:text-slate-100 text-xs font-bold inline-flex items-center justify-center gap-1.5 cursor-pointer"
                >
                  <RefreshCw className="w-4 h-4" />
                  <span>{lang === 'ur' ? 'دوبارہ لیں' : 'Retake'}</span>
                </button>
                <button
                  type="button"
                  onClick={handleConfirmSelfie}
                  className="flex-1 min-h-[48px] rounded-2xl bg-emerald-500 hover:bg-emerald-400 text-[#05140E] text-xs font-extrabold inline-flex items-center justify-center gap-1.5 cursor-pointer"
                >
                  <Check className="w-4 h-4" />
                  <span>{lang === 'ur' ? 'سیلفی استعمال کریں' : 'Use Live Selfie'}</span>
                </button>
              </>
            ) : (
              <button
                type="button"
                disabled={loading}
                onClick={handleCaptureFrame}
                className="w-full min-h-[50px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] text-sm font-extrabold inline-flex items-center justify-center gap-2 cursor-pointer"
              >
                <Camera className="w-5 h-5" />
                <span>
                  {lang === 'ur' ? 'لائیو سیلفی کیپچر کریں' : 'Capture Live Selfie'}
                </span>
              </button>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
