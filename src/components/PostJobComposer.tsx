import React, { useEffect, useRef, useState } from 'react';
import { toast } from 'sonner';
import {
  AlertCircle,
  ArrowLeft,
  Camera,
  CheckCircle2,
  Loader2,
  Mic,
  Sparkles,
  Square,
  Trash2,
} from 'lucide-react';
import type { AiJobAnalysisResult, JobUrgency, TradeCategory } from '../types';
import { formatPkr } from '../lib/domain';
import {
  getNeighborhoodById,
  KARACHI_NEIGHBORHOODS,
  t,
  TRADE_LIST,
  TRADES,
} from '../lib/i18n';
import { apiFetch } from '../lib/api';
import {
  pickSupportedAudioMimeType,
  requestCurrentGpsLocation,
  requestMicrophoneStream,
} from '../lib/devicePermissions';
import {
  validateAndUploadImage,
  validateAndUploadVoiceNote,
} from '../lib/storage';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { isUuid } from '../lib/supabaseMarketplace';
import { SafePhoto, TradeIcon } from './SharedUi';

interface PostJobComposerProps {
  initialTrade?: TradeCategory;
  directWorkerId?: string;
  initialVoiceCapture?: {
    dataUrl: string;
    base64: string;
    mimeType: string;
    durationSec: number;
  };
  onBack: () => void;
  onJobCreated: (jobId: string) => void;
}

const OFFER_CHIPS: (number | null)[] = [500, 800, 1200, 2000, null];

export function PostJobComposer({
  initialTrade = 'plumber',
  directWorkerId,
  initialVoiceCapture,
  onBack,
  onJobCreated,
}: PostJobComposerProps) {
  const state = useMarketplaceStore();
  const lang = state.language;
  const copy = t(lang);

  const directWorker = directWorkerId
    ? state.workers.find((w) => w.id === directWorkerId)
    : undefined;

  const [trade, setTrade] = useState<TradeCategory>(initialTrade);
  const [neighborhoodId, setNeighborhoodId] = useState(
    state.selectedNeighborhoodId
  );
  const [addressNote, setAddressNote] = useState('');
  const [description, setDescription] = useState('');
  const [titleEn, setTitleEn] = useState('');
  const [titleUr, setTitleUr] = useState('');
  const [urgency, setUrgency] = useState<JobUrgency>('same_day');
  const [offerPrice, setOfferPrice] = useState<number | null>(800);
  const [customOffer, setCustomOffer] = useState('');
  const [photos, setPhotos] = useState<string[]>([]);

  // Voice recording state (hydrated if captured via Map Voice-Orb!)
  const [isRecording, setIsRecording] = useState(false);
  const [recordSeconds, setRecordSeconds] = useState(
    initialVoiceCapture?.durationSec ?? 0
  );
  const [voiceUrl, setVoiceUrl] = useState<string | null>(
    initialVoiceCapture?.dataUrl ?? null
  );
  const [voicePreviewUrl, setVoicePreviewUrl] = useState<string | null>(
    initialVoiceCapture?.dataUrl ?? null
  );
  const [voiceBase64, setVoiceBase64] = useState<string | null>(
    initialVoiceCapture?.base64 ?? null
  );
  const [voiceMimeType, setVoiceMimeType] = useState<string>(
    initialVoiceCapture?.mimeType ?? 'audio/webm'
  );
  const [voiceError, setVoiceError] = useState<string | null>(null);
  const [photoError, setPhotoError] = useState<string | null>(null);
  const [photoUploading, setPhotoUploading] = useState(false);

  // Gemini AI analysis state
  const [aiLoading, setAiLoading] = useState(false);
  const [aiResult, setAiResult] = useState<AiJobAnalysisResult | null>(null);
  const [aiError, setAiError] = useState<string | null>(null);
  const [formError, setFormError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [customerGps, setCustomerGps] = useState<{ lat: number; lng: number } | null>(null);

  const submitLockRef = useRef(false);
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const timerRef = useRef<number | null>(null);
  const streamRef = useRef<MediaStream | null>(null);

  useEffect(() => {
    void requestCurrentGpsLocation(lang).then((res) => {
      if (res.ok && typeof res.lat === 'number' && typeof res.lng === 'number') {
        setCustomerGps({ lat: res.lat, lng: res.lng });
      }
    });
    return () => {
      if (timerRef.current) window.clearInterval(timerRef.current);
      streamRef.current?.getTracks().forEach((tr) => tr.stop());
    };
  }, [lang]);

  const stopRecording = () => {
    if (timerRef.current) {
      window.clearInterval(timerRef.current);
      timerRef.current = null;
    }
    if (mediaRecorderRef.current && mediaRecorderRef.current.state !== 'inactive') {
      mediaRecorderRef.current.stop();
    }
    setIsRecording(false);
  };

  const startRecording = async () => {
    setVoiceError(null);
    setAiError(null);

    const { stream, error } = await requestMicrophoneStream(lang);
    if (!stream || error) {
      setVoiceError(error || 'Unable to access microphone.');
      return;
    }

    try {
      streamRef.current = stream;
      const mimeType = pickSupportedAudioMimeType();

      const recorder = mimeType
        ? new MediaRecorder(stream, { mimeType })
        : new MediaRecorder(stream);

      chunksRef.current = [];
      recorder.ondataavailable = (event) => {
        if (event.data && event.data.size > 0) {
          chunksRef.current.push(event.data);
        }
      };

      recorder.onerror = () => {
        setVoiceError(
          lang === 'ur'
            ? 'آڈیو ریکارڈنگ کے دوران خرابی آئی۔ نیچے مسئلہ لکھیں۔'
            : 'Audio recording failed on this device. Please describe the issue in text below.'
        );
        stopRecording();
      };

      recorder.onstop = () => {
        const finalMime = recorder.mimeType || mimeType || 'audio/webm';
        const blob = new Blob(chunksRef.current, { type: finalMime });
        setVoiceMimeType(finalMime);

        void validateAndUploadVoiceNote({
          blob,
          userId: state.authUser?.id,
          maxSizeMb: 10,
        })
          .then((res) => {
            if (!res.ok) {
              setVoiceError(
                res.error ||
                  'Could not process recorded audio clip. Please type your issue below.'
              );
              return;
            }
            if (res.ref) setVoiceUrl(res.ref);
            if (res.previewUrl) {
              setVoicePreviewUrl(res.previewUrl);
              const commaIdx = res.previewUrl.indexOf(',');
              if (commaIdx !== -1) {
                setVoiceBase64(res.previewUrl.slice(commaIdx + 1));
              }
            }
          })
          .catch(() => {
            setVoiceError(
              'Could not process recorded audio clip. Please type your issue below.'
            );
          });
        stream.getTracks().forEach((tr) => tr.stop());
      };

      mediaRecorderRef.current = recorder;
      recorder.start();
      setRecordSeconds(0);
      setIsRecording(true);

      timerRef.current = window.setInterval(() => {
        setRecordSeconds((prev) => {
          if (prev >= 14) {
            stopRecording();
            return 15;
          }
          return prev + 1;
        });
      }, 1000);
    } catch {
      stream.getTracks().forEach((tr) => tr.stop());
      setVoiceError(
        lang === 'ur'
          ? 'مائیکروفون ریکارڈر شروع نہیں ہو سکا۔ نیچے مسئلہ لکھیں۔'
          : 'Could not initialize audio recorder on this mobile WebView. Type your problem below.'
      );
    }
  };

  const handlePhotoUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    setPhotoError(null);
    const files = Array.from(e.target.files ?? []).slice(0, 3 - photos.length);
    e.target.value = '';
    if (files.length === 0) return;

    setPhotoUploading(true);
    try {
      for (const file of files) {
        const res = await validateAndUploadImage({
          file,
          bucket: 'job-media',
          userId: state.authUser?.id,
          maxSizeMb: 8,
        });
        if (!res.ok) {
          setPhotoError(res.error || 'Failed to validate or upload image.');
          continue;
        }
        if (res.ref) {
          setPhotos((prev) => (prev.length < 3 ? [...prev, res.ref!] : prev));
        }
      }
    } finally {
      setPhotoUploading(false);
    }
  };

  const handleAnalyzeWithAi = async () => {
    setAiError(null);
    setFormError(null);

    if (!voiceBase64 && !description.trim()) {
      setAiError(
        lang === 'ur'
          ? 'پہلے وائس نوٹ ریکارڈ کریں یا مسئلہ نیچے لکھیں۔'
          : 'Record a voice note or describe your repair problem first.'
      );
      return;
    }

    setAiLoading(true);
    try {
      const area = getNeighborhoodById(neighborhoodId);
      const response = await apiFetch('/api/analyze-job', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          text: description.trim(),
          audioBase64: voiceBase64 || undefined,
          audioMimeType: voiceMimeType,
          neighborhood: area.nameEn,
          language: lang,
        }),
      });

      const data = await response.json();
      if (!response.ok) {
        throw new Error(data?.error || 'AI analysis failed.');
      }

      const result = data as AiJobAnalysisResult;
      setAiResult(result);
      setTrade(result.trade);
      setTitleEn(result.titleEn);
      setTitleUr(result.titleUr);
      setUrgency(result.urgency);
      if (result.transcript && !description.trim()) {
        setDescription(result.transcript);
      }
      if (result.suggestedOfferPkr) {
        setOfferPrice(result.suggestedOfferPkr);
        setCustomOffer(String(result.suggestedOfferPkr));
      }
    } catch (err: unknown) {
      const message =
        err instanceof Error
          ? err.message
          : 'Could not reach Gemini AI analyzer right now.';
      setAiError(message);
    } finally {
      setAiLoading(false);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (submitLockRef.current || submitting) return;
    setFormError(null);

    const trimmedDesc = description.trim();
    const finalTitleEn =
      titleEn.trim() || (trimmedDesc ? trimmedDesc.slice(0, 72) : '');

    if (!finalTitleEn && !voiceUrl) {
      setFormError(
        lang === 'ur'
          ? 'براہ کرم مسئلے کی تفصیل لکھیں یا وائس نوٹ ریکارڈ کریں۔'
          : 'Please describe the repair problem or attach a voice note before broadcasting.'
      );
      return;
    }

    submitLockRef.current = true;
    setSubmitting(true);
    try {
      const numericCustom = Number(customOffer);
      const resolvedOffer =
        customOffer.trim() && !Number.isNaN(numericCustom) && numericCustom >= 300
          ? Math.round(numericCustom)
          : offerPrice;

      const created = await marketplaceStore.createJobAsync({
        customerName: state.authUser?.name || 'Karachi Homeowner',
        customerPhone: state.authUser?.phone || '+92 300-8219402',
        trade,
        titleEn: finalTitleEn || `${TRADES[trade].labelEn} service needed`,
        titleUr:
          titleUr.trim() ||
          finalTitleEn ||
          `${TRADES[trade].labelUr} کی فوری ضرورت ہے`,
        description:
          trimmedDesc ||
          aiResult?.transcript ||
          'Voice note attached — listen for details.',
        aiSummaryEn: aiResult?.summaryEn,
        aiSummaryUr: aiResult?.summaryUr,
        urgency,
        neighborhoodId,
        lat: customerGps?.lat,
        lng: customerGps?.lng,
        addressNote: addressNote.trim() || 'Near main road',
        offerPricePkr: resolvedOffer,
        estimatedMinPkr: aiResult?.estimatedMinPkr,
        estimatedMaxPkr: aiResult?.estimatedMaxPkr,
        photos,
        voiceNoteDataUrl: voiceUrl ?? undefined,
        voiceNoteDurationSec: voiceUrl ? Math.max(1, recordSeconds) : undefined,
        voiceNoteTranscript: aiResult?.transcript,
        directWorkerId,
      });

      if (directWorker && !isUuid(created.id)) {
        marketplaceStore.submitBid({
          jobId: created.id,
          workerId: directWorker.id,
          amountPkr: resolvedOffer ?? directWorker.startingRatePkr,
          etaMinutes: 18,
          note: `Direct request received by ${directWorker.fullName} — ready to depart.`,
        });
      }

      toast.success(
        lang === 'ur'
          ? 'آپ کا کام قریبی تصدیق شدہ استادوں کو بھیج دیا گیا!'
          : 'Request broadcasted to nearby verified Ustads!'
      );
      onJobCreated(created.id);
    } finally {
      submitLockRef.current = false;
      setSubmitting(false);
    }
  };

  return (
    <div className="max-w-3xl mx-auto space-y-6">
      <div className="flex items-center gap-3">
        <button
          type="button"
          onClick={onBack}
          aria-label="Back to Karachi Radar Map"
          className="min-w-[48px] min-h-[48px] rounded-2xl liquid-glass flex items-center justify-center text-zinc-800 dark:text-slate-200 cursor-pointer"
        >
          <ArrowLeft className="w-5 h-5" />
        </button>
        <div>
          <h1
            className={`text-2xl font-extrabold tracking-tight text-zinc-950 dark:text-white ${
              lang === 'ur' ? 'font-urdu' : ''
            }`}
          >
            {copy.postJobHeading}
          </h1>
          <p className="text-sm text-zinc-600 dark:text-slate-400">
            {copy.postJobSub}
          </p>
        </div>
      </div>

      {directWorker && (
        <div className="rounded-2xl bg-emerald-500/12 border border-emerald-500/35 px-4 py-3 text-sm text-emerald-900 dark:text-emerald-200 flex items-center justify-between gap-3">
          <span>
            {lang === 'ur' ? 'براہ راست درخواست:' : 'Direct request for'}{' '}
            <strong>{directWorker.fullName}</strong> (
            {TRADES[directWorker.trade].labelEn})
          </span>
          <span className="font-mono-num text-xs font-bold text-emerald-700 dark:text-emerald-300">
            {formatPkr(directWorker.startingRatePkr)}+
          </span>
        </div>
      )}

      <form onSubmit={handleSubmit} className="space-y-5">
        {/* Step 1: Select Trade Category */}
        <section className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
          <label className="block text-sm font-extrabold text-zinc-900 dark:text-slate-100">
            1. {lang === 'ur' ? 'کام کی قسم منتخب کریں' : 'Select Trade Category'}
          </label>
          <div className="grid grid-cols-2 sm:grid-cols-3 gap-2.5">
            {TRADE_LIST.map((item) => {
              const selected = trade === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => setTrade(item.id)}
                  className={`min-h-[54px] px-3.5 py-3 rounded-2xl border text-left flex items-center gap-2.5 transition-all cursor-pointer ${
                    selected
                      ? 'bg-[#09090B] dark:bg-emerald-500 border-[#09090B] dark:border-emerald-400 text-white dark:text-[#05140E] shadow-md'
                      : 'bento-tile text-zinc-800 dark:text-slate-200 hover:scale-[1.01]'
                  }`}
                >
                  <TradeIcon trade={item.id} className="w-4 h-4 shrink-0" />
                  <div className="min-w-0">
                    <p className="text-sm font-bold truncate">
                      {lang === 'ur' ? item.labelUr : item.labelEn}
                    </p>
                    <p
                      className={`text-[11px] font-mono-num ${
                        selected
                          ? 'text-emerald-300 dark:text-[#05140E]/80'
                          : 'text-zinc-500 dark:text-slate-400'
                      }`}
                    >
                      ~{formatPkr(item.avgRatePkr)}
                    </p>
                  </div>
                </button>
              );
            })}
          </div>
        </section>

        {/* Step 2: Voice Note Recorder + Problem Text + Gemini AI Analyzer */}
        <section className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
          <div className="flex items-center justify-between gap-3">
            <label
              htmlFor="problem-description"
              className="text-sm font-extrabold text-zinc-900 dark:text-slate-100"
            >
              2.{' '}
              {lang === 'ur'
                ? 'وائس نوٹ ریکارڈ کریں یا مسئلہ لکھیں'
                : 'Voice Note (15s) or Problem Description'}
            </label>
            <span className="text-xs font-mono-num font-semibold text-zinc-500 dark:text-slate-400">
              {isRecording
                ? `0:${String(recordSeconds).padStart(2, '0')} / 0:15`
                : 'Urdu / English'}
            </span>
          </div>

          <div className="bento-tile rounded-2xl p-4 space-y-3">
            <div className="flex flex-wrap items-center gap-3">
              {!isRecording ? (
                <button
                  type="button"
                  onClick={startRecording}
                  className="min-h-[48px] px-4 py-2.5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500/20 dark:hover:bg-emerald-500/30 border border-emerald-500/40 text-emerald-400 dark:text-emerald-300 font-bold text-sm flex items-center gap-2 transition-colors cursor-pointer"
                >
                  <Mic className="w-4 h-4" />
                  <span>{copy.recordVoice}</span>
                </button>
              ) : (
                <button
                  type="button"
                  onClick={stopRecording}
                  className="min-h-[48px] px-4 py-2.5 rounded-2xl bg-rose-500 hover:bg-rose-400 text-white font-bold text-sm flex items-center gap-2 transition-colors cursor-pointer"
                >
                  <Square className="w-4 h-4 fill-current" />
                  <span>
                    {copy.stopRecording} ({15 - recordSeconds}s)
                  </span>
                </button>
              )}

              <div
                aria-hidden="true"
                className="flex items-center gap-1 h-8 flex-1 min-w-[120px] px-2"
              >
                {[35, 65, 90, 50, 80, 45, 95, 60, 40, 85, 55, 70, 35, 75].map(
                  (h, idx) => (
                    <span
                      key={idx}
                      className={`w-1 rounded-full transition-all duration-150 ${
                        isRecording
                          ? 'bg-emerald-500 animate-pulse'
                          : voiceUrl
                          ? 'bg-emerald-500/80'
                          : 'bg-zinc-300 dark:bg-slate-700'
                      }`}
                      style={{
                        height: isRecording
                          ? `${((h + recordSeconds * 17 + idx * 11) % 75) + 25}%`
                          : voiceUrl
                          ? `${Math.max(24, h * 0.65)}%`
                          : '22%',
                      }}
                    />
                  )
                )}
              </div>

              {voiceUrl && (
                <button
                  type="button"
                  aria-label="Delete recorded voice note"
                  onClick={() => {
                    setVoiceUrl(null);
                    setVoicePreviewUrl(null);
                    setVoiceBase64(null);
                    setRecordSeconds(0);
                  }}
                  className="min-w-[44px] min-h-[44px] rounded-xl bg-zinc-200 dark:bg-slate-800 hover:bg-rose-500/20 text-zinc-700 dark:text-slate-300 flex items-center justify-center cursor-pointer"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              )}
            </div>

            {voicePreviewUrl && (
              <audio controls src={voicePreviewUrl} className="w-full h-10 rounded-lg" />
            )}

            {voiceError && (
              <p className="text-xs font-medium text-amber-700 dark:text-amber-300 flex items-center gap-1.5">
                <AlertCircle className="w-4 h-4 shrink-0" />
                <span>{voiceError}</span>
              </p>
            )}
          </div>

          <textarea
            id="problem-description"
            rows={3}
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            placeholder={
              lang === 'ur'
                ? 'مثال: گلشن 13-D میں کچن سنک کا پائپ لیک ہو رہا ہے اور پانی فرش پر جمع ہو رہا ہے...'
                : 'Example: Kitchen sink drain pipe is leaking in Gulshan Block 13-D, need a plumber urgently...'
            }
            className="w-full rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-4 py-3 text-sm text-zinc-950 dark:text-slate-100 placeholder:text-zinc-400 dark:placeholder:text-slate-500"
          />

          <div className="flex flex-wrap items-center justify-between gap-3">
            <button
              type="button"
              onClick={handleAnalyzeWithAi}
              disabled={aiLoading}
              className="min-h-[48px] px-4 py-2.5 rounded-2xl bg-amber-500/15 hover:bg-amber-500/25 border border-amber-500/40 text-amber-800 dark:text-amber-300 font-bold text-sm flex items-center gap-2 transition-colors disabled:opacity-60 cursor-pointer"
            >
              {aiLoading ? (
                <Loader2 className="w-4 h-4 animate-spin" />
              ) : (
                <Sparkles className="w-4 h-4 text-amber-600 dark:text-amber-400" />
              )}
              <span>{aiLoading ? copy.analyzingAi : copy.transcribeAi}</span>
            </button>

            <button
              type="button"
              onClick={() =>
                setDescription(
                  'Split inverter AC cooling nahi kar raha aur indoor unit se pani tapak raha hai, Gulshan Block 13-D.'
                )
              }
              className="text-xs font-semibold text-zinc-600 dark:text-slate-400 hover:text-emerald-700 dark:hover:text-emerald-400 underline underline-offset-4 cursor-pointer"
            >
              {lang === 'ur' ? 'مثال بھریں' : 'Fill sample Urdu/English problem'}
            </button>
          </div>

          {aiError && (
            <div
              role="alert"
              className="rounded-2xl bg-rose-500/12 border border-rose-500/30 px-4 py-3 text-xs text-rose-800 dark:text-rose-200 flex items-start gap-2"
            >
              <AlertCircle className="w-4 h-4 shrink-0 mt-0.5 text-rose-500" />
              <span>{aiError}</span>
            </div>
          )}

          {aiResult && (
            <div className="rounded-2xl bg-emerald-500/12 border border-emerald-500/35 p-4 space-y-2">
              <div className="flex items-center justify-between gap-2">
                <span className="text-xs font-bold text-emerald-700 dark:text-emerald-300 inline-flex items-center gap-1.5">
                  <CheckCircle2 className="w-4 h-4" />
                  AI Estimate Ready
                </span>
                <span className="text-xs font-mono-num text-amber-700 dark:text-amber-300 font-bold">
                  Est. {formatPkr(aiResult.estimatedMinPkr)} –{' '}
                  {formatPkr(aiResult.estimatedMaxPkr)}
                </span>
              </div>
              <p className="text-sm font-bold text-zinc-950 dark:text-slate-100">
                {lang === 'ur' ? aiResult.titleUr : aiResult.titleEn}
              </p>
              <p className="text-xs text-zinc-700 dark:text-slate-300">
                {lang === 'ur' ? aiResult.summaryUr : aiResult.summaryEn}
              </p>
            </div>
          )}
        </section>

        {/* Step 3: Photo Attachments */}
        <section className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
          <div className="flex items-center justify-between">
            <span className="text-sm font-extrabold text-zinc-900 dark:text-slate-100">
              3. {copy.photosLabel}
            </span>
            <span className="text-xs font-mono-num font-semibold text-zinc-500 dark:text-slate-400">
              {photos.length} / 3
            </span>
          </div>

          <div className="grid grid-cols-3 gap-3">
            {photos.map((src, idx) => (
              <div
                key={idx}
                className="relative aspect-[4/3] rounded-2xl overflow-hidden border border-zinc-900/10 dark:border-white/10 bento-tile"
              >
                <SafePhoto
                  src={src}
                  alt={`Problem attachment ${idx + 1}`}
                  className="w-full h-full object-cover"
                />
                <button
                  type="button"
                  aria-label={`Remove photo ${idx + 1}`}
                  onClick={() =>
                    setPhotos((prev) => prev.filter((_, i) => i !== idx))
                  }
                  className="absolute top-1.5 right-1.5 w-8 h-8 rounded-xl bg-black/75 text-white flex items-center justify-center hover:bg-rose-600 cursor-pointer"
                >
                  <Trash2 className="w-3.5 h-3.5" />
                </button>
              </div>
            ))}

            {photos.length < 3 && (
              <label className="aspect-[4/3] rounded-2xl border border-dashed border-zinc-400/70 dark:border-slate-700 hover:border-emerald-500 bento-tile flex flex-col items-center justify-center gap-1.5 text-zinc-600 dark:text-slate-400 hover:text-emerald-700 dark:hover:text-emerald-400 cursor-pointer transition-colors">
                <Camera className="w-5 h-5" />
                <span className="text-xs font-bold">
                  {photoUploading ? 'Uploading...' : copy.addPhoto}
                </span>
                <input
                  type="file"
                  accept="image/*"
                  multiple
                  onChange={handlePhotoUpload}
                  className="sr-only"
                />
              </label>
            )}
          </div>

          {photoError && (
            <p
              role="alert"
              className="text-xs font-medium text-amber-700 dark:text-amber-300 flex items-center gap-1.5"
            >
              <AlertCircle className="w-4 h-4 shrink-0" />
              <span>{photoError}</span>
            </p>
          )}

          {photos.length < 3 && (
            <div className="flex flex-wrap items-center gap-3 pt-1 text-xs text-zinc-600 dark:text-slate-400">
              <span>{lang === 'ur' ? 'فوری ڈیمو تصویر:' : 'Quick demo photo:'}</span>
              <button
                type="button"
                onClick={() =>
                  setPhotos((prev) =>
                    prev.length < 3
                      ? [...prev, '/src/assets/images/job_pipe_leak_1796374519308.jpg']
                      : prev
                  )
                }
                className="font-bold text-emerald-700 dark:text-emerald-400 hover:underline cursor-pointer"
              >
                + Pipe Leak Photo
              </button>
              <button
                type="button"
                onClick={() =>
                  setPhotos((prev) =>
                    prev.length < 3
                      ? [...prev, '/src/assets/images/job_ac_unit_1796374518710.jpg']
                      : prev
                  )
                }
                className="font-bold text-emerald-700 dark:text-emerald-400 hover:underline cursor-pointer"
              >
                + AC Unit Photo
              </button>
            </div>
          )}
        </section>

        {/* Step 4: Offer Price (PKR) & Neighborhood */}
        <section className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
          <label className="block text-sm font-extrabold text-zinc-900 dark:text-slate-100">
            4. {copy.offerPriceLabel}
          </label>

          <div className="flex flex-wrap gap-2">
            {OFFER_CHIPS.map((amount) => {
              const isSelected = !customOffer.trim() && offerPrice === amount;
              return (
                <button
                  key={amount === null ? 'ask' : amount}
                  type="button"
                  onClick={() => {
                    setOfferPrice(amount);
                    setCustomOffer('');
                  }}
                  className={`min-h-[48px] px-4 py-2 rounded-2xl border text-sm font-bold font-mono-num transition-all cursor-pointer ${
                    isSelected
                      ? 'bg-amber-500 border-amber-500 text-[#181002] shadow-md shadow-amber-500/20'
                      : 'bento-tile text-zinc-800 dark:text-slate-200 hover:scale-[1.02]'
                  }`}
                >
                  {amount === null ? copy.askForBids : formatPkr(amount)}
                </button>
              );
            })}
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label
                htmlFor="custom-pkr-offer"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
              >
                {lang === 'ur' ? 'اپنی مرضی کا کرایہ (PKR)' : 'Custom Offer Amount (PKR)'}
              </label>
              <input
                id="custom-pkr-offer"
                type="number"
                min={300}
                step={50}
                value={customOffer}
                onChange={(e) => setCustomOffer(e.target.value)}
                placeholder="e.g. 1500"
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-amber-500/50 focus:outline-none px-3.5 text-sm font-mono-num text-zinc-950 dark:text-slate-100"
              />
            </div>

            <div>
              <label
                htmlFor="job-neighborhood"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
              >
                {copy.yourArea}
              </label>
              <select
                id="job-neighborhood"
                value={neighborhoodId}
                onChange={(e) => setNeighborhoodId(e.target.value)}
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm font-medium text-zinc-950 dark:text-slate-100"
              >
                {KARACHI_NEIGHBORHOODS.map((n) => (
                  <option
                    key={n.id}
                    value={n.id}
                    className="bg-white dark:bg-[#111827] text-zinc-950 dark:text-slate-100"
                  >
                    {lang === 'ur' ? n.nameUr : n.nameEn}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div>
            <label
              htmlFor="address-note"
              className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
            >
              {lang === 'ur'
                ? 'گلی / فلیٹ / مشہور نشانی (اختیاری)'
                : 'Street / Building Landmark (Optional)'}
            </label>
            <input
              id="address-note"
              type="text"
              value={addressNote}
              onChange={(e) => setAddressNote(e.target.value)}
              placeholder="e.g. Street 4, near Disco Bakery, Flat 302"
              className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-slate-100"
            />
          </div>
        </section>

        {formError && (
          <div
            role="alert"
            className="rounded-2xl bg-rose-500/12 border border-rose-500/35 px-4 py-3 text-sm text-rose-800 dark:text-rose-200 flex items-center gap-2"
          >
            <AlertCircle className="w-4 h-4 text-rose-500 shrink-0" />
            <span>{formError}</span>
          </div>
        )}

        <button
          type="submit"
          disabled={submitting || photoUploading}
          className="w-full min-h-[54px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 disabled:opacity-60 dark:bg-emerald-500 dark:hover:bg-emerald-400 active:scale-[0.99] text-white dark:text-[#05140E] font-extrabold text-base transition-all shadow-xl shadow-zinc-950/15 dark:shadow-emerald-500/25 cursor-pointer"
        >
          {submitting
            ? lang === 'ur'
              ? 'بھیجا جا رہا ہے...'
              : 'Broadcasting Job...'
            : copy.broadcastJob}
        </button>
      </form>
    </div>
  );
}
