import React, { useEffect, useRef } from 'react';
import L from 'leaflet';
import type { KarachiNeighborhood, Language } from '../types';
import type { NearbyWorkerResult } from '../lib/domain';
import type { ResolvedTheme } from '../lib/theme';
import { TRADES } from '../lib/i18n';

interface KarachiRadarMapProps {
  center: KarachiNeighborhood;
  workers: NearbyWorkerResult[];
  selectedWorkerId?: string | null;
  onSelectWorker?: (worker: NearbyWorkerResult) => void;
  routeTarget?: {
    workerLat: number;
    workerLng: number;
    workerName: string;
    progressPct: number;
    isLiveGps?: boolean;
  } | null;
  lang: Language;
  theme?: ResolvedTheme;
  fullBleed?: boolean;
  className?: string;
}

const TRADE_SVG_PATHS: Record<string, string> = {
  plumber:
    '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
  sanitary:
    '<path d="M12 2.69l5.66 5.66a8 8 0 1 1-11.31 0z"/>',
  carpenter:
    '<path d="m15 12-8.5 8.5c-.83.83-2.17.83-3 0 0 0 0 0 0 0a2.12 2.12 0 0 1 0-3L12 9"/><path d="M17.64 15 22 10.64"/><path d="m20.91 11.7-1.25-1.25c-.6-.6-.93-1.4-.93-2.25v-.86L16.01 4.6a5.56 5.56 0 0 0-3.94-1.64H9l.92.82A6.18 6.18 0 0 1 12 8.4v1.56l2 2h2.47l2.26 1.91"/>',
  electrician:
    '<polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/>',
  ac_tech:
    '<path d="M17.7 7.7a2.5 2.5 0 1 1 1.8 4.3H2"/><path d="M9.6 4.6A2 2 0 1 1 11 8H2"/><path d="M12.6 19.4A2 2 0 1 0 14 16H2"/>',
  painter:
    '<path d="m19 11-8-8-8.6 8.6a2 2 0 0 0 0 2.8l5.2 5.2c.8.8 2 .8 2.8 0L19 11Z"/><path d="m5 2 5 5"/><path d="M2 13h15"/><path d="M22 20a2 2 0 1 1-4 0c0-1.6 1.7-2.4 2-4 .3 1.6 2 2.4 2 4Z"/>',
};

export function KarachiRadarMap({
  center,
  workers,
  selectedWorkerId,
  onSelectWorker,
  routeTarget,
  lang,
  theme = 'daylight',
  fullBleed = false,
  className = 'h-[420px] lg:h-[560px]',
}: KarachiRadarMapProps) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<L.Map | null>(null);
  const radarLayerRef = useRef<L.LayerGroup | null>(null);
  const markersLayerRef = useRef<L.LayerGroup | null>(null);
  const routeLayerRef = useRef<L.LayerGroup | null>(null);
  const onSelectWorkerRef = useRef(onSelectWorker);
  onSelectWorkerRef.current = onSelectWorker;

  const isDark = theme === 'obsidian';

  // Mount Leaflet map once
  useEffect(() => {
    if (!containerRef.current || mapRef.current) return;

    const map = L.map(containerRef.current, {
      center: [center.lat || 24.918, center.lng || 67.1245],
      zoom: 14,
      zoomControl: !fullBleed,
      attributionControl: true,
    });

    if (fullBleed) {
      L.control.zoom({ position: 'bottomright' }).addTo(map);
    }

    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap',
      maxZoom: 19,
    }).addTo(map);

    radarLayerRef.current = L.layerGroup().addTo(map);
    routeLayerRef.current = L.layerGroup().addTo(map);
    markersLayerRef.current = L.layerGroup().addTo(map);
    mapRef.current = map;

    const timer = window.setTimeout(() => {
      map.invalidateSize();
    }, 180);

    const onResize = () => map.invalidateSize();
    window.addEventListener('resize', onResize);

    return () => {
      window.clearTimeout(timer);
      window.removeEventListener('resize', onResize);
      map.remove();
      mapRef.current = null;
      radarLayerRef.current = null;
      markersLayerRef.current = null;
      routeLayerRef.current = null;
    };
  }, [fullBleed]);

  // Re-center and draw Electric Emerald live radar rings
  useEffect(() => {
    const map = mapRef.current;
    const radarLayer = radarLayerRef.current;
    if (!map || !radarLayer) return;

    map.setView([center.lat, center.lng], 14, { animate: true });
    radarLayer.clearLayers();

    // Outer 3.5 km & inner 1.5 km Electric Emerald radar circles
    L.circle([center.lat, center.lng], {
      radius: 3500,
      color: '#10B981',
      weight: 1.2,
      opacity: isDark ? 0.42 : 0.48,
      fillColor: '#10B981',
      fillOpacity: isDark ? 0.05 : 0.06,
      dashArray: '6 8',
    }).addTo(radarLayer);

    L.circle([center.lat, center.lng], {
      radius: 1500,
      color: '#10B981',
      weight: 1.75,
      opacity: isDark ? 0.62 : 0.65,
      fillColor: '#10B981',
      fillOpacity: isDark ? 0.09 : 0.1,
    }).addTo(radarLayer);

    // Pulsing user location beacon in Electric Emerald
    const coreBorder = isDark ? '#090D16' : '#FFFFFF';
    const userIcon = L.divIcon({
      className: 'karachi-radar-user-pin',
      iconSize: [64, 64],
      iconAnchor: [32, 32],
      html: `
        <div style="position:relative;width:64px;height:64px;display:flex;align-items:center;justify-content:center;">
          <span class="radar-pulse-ring" style="position:absolute;width:48px;height:48px;border-radius:9999px;border:2px solid #10B981;background:rgba(16,185,129,0.22);"></span>
          <span class="radar-pulse-ring-delayed" style="position:absolute;width:48px;height:48px;border-radius:9999px;border:1.5px solid #10B981;background:rgba(16,185,129,0.14);"></span>
          <span style="position:relative;width:16px;height:16px;border-radius:9999px;background:#10B981;border:3px solid ${coreBorder};box-shadow:0 0 0 4px rgba(16,185,129,0.38);"></span>
        </div>
      `,
    });

    L.marker([center.lat, center.lng], {
      icon: userIcon,
      interactive: false,
    }).addTo(radarLayer);
  }, [center.id, center.lat, center.lng, isDark]);

  // Draw theme-adaptive Liquid Glass worker markers
  useEffect(() => {
    const markersLayer = markersLayerRef.current;
    if (!markersLayer) return;

    markersLayer.clearLayers();

    if (routeTarget) return;

    workers.forEach((worker) => {
      const meta = TRADES[worker.trade];
      const isSelected = selectedWorkerId === worker.id;
      const svgInner = TRADE_SVG_PATHS[worker.trade] || TRADE_SVG_PATHS.plumber;
      const firstName = worker.fullName.replace(/^Ustad\s+/i, '').split(' ')[0];

      const pinBg = isSelected
        ? '#10B981'
        : isDark
        ? 'rgba(17,24,39,0.92)'
        : 'rgba(255,255,255,0.94)';
      const pinColor = isSelected
        ? '#05140E'
        : isDark
        ? '#F8FAFC'
        : '#09090B';
      const pinBorder = isSelected
        ? '#FFFFFF'
        : meta.pinColor;

      const labelBg = isDark
        ? 'rgba(9,13,22,0.88)'
        : 'rgba(255,255,255,0.92)';
      const labelBorder = isDark
        ? 'rgba(255,255,255,0.16)'
        : 'rgba(15,23,42,0.12)';
      const labelFg = isDark ? '#F8FAFC' : '#09090B';
      const shadow = isDark
        ? '0 10px 24px rgba(0,0,0,0.65)'
        : '0 10px 24px rgba(15,23,42,0.18)';

      const markerIcon = L.divIcon({
        className: 'karachi-worker-marker',
        iconSize: [48, 56],
        iconAnchor: [24, 24],
        html: `
          <div style="position:relative;display:flex;flex-direction:column;align-items:center;cursor:pointer;">
            <div style="
              width:${isSelected ? 46 : 40}px;
              height:${isSelected ? 46 : 40}px;
              border-radius:14px;
              background:${pinBg};
              border:2px solid ${pinBorder};
              color:${pinColor};
              display:flex;
              align-items:center;
              justify-content:center;
              box-shadow:${shadow};
              backdrop-filter:blur(12px);
              transition:transform 180ms cubic-bezier(0.16, 1, 0.3, 1);
            ">
              <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">${svgInner}</svg>
            </div>
            <div style="
              margin-top:4px;
              padding:2px 8px;
              border-radius:9999px;
              background:${labelBg};
              border:1px solid ${labelBorder};
              color:${labelFg};
              font-size:10px;
              font-weight:700;
              white-space:nowrap;
              letter-spacing:0.01em;
              box-shadow:${shadow};
              backdrop-filter:blur(12px);
            ">${firstName} · ${worker.distanceKm}km</div>
          </div>
        `,
      });

      const marker = L.marker([worker.lat, worker.lng], {
        icon: markerIcon,
        title: `${worker.fullName} (${meta.labelEn})`,
      });

      marker.on('click', () => {
        onSelectWorkerRef.current?.(worker);
      });

      marker.addTo(markersLayer);
    });
  }, [workers, selectedWorkerId, routeTarget, isDark]);

  // Draw live arrival route polyline for active job tracking
  useEffect(() => {
    const routeLayer = routeLayerRef.current;
    const map = mapRef.current;
    if (!routeLayer || !map) return;

    routeLayer.clearLayers();
    if (!routeTarget) return;

    const progress = Math.max(0, Math.min(100, routeTarget.progressPct)) / 100;
    const currentLat = routeTarget.isLiveGps
      ? routeTarget.workerLat
      : routeTarget.workerLat + (center.lat - routeTarget.workerLat) * progress;
    const currentLng = routeTarget.isLiveGps
      ? routeTarget.workerLng
      : routeTarget.workerLng + (center.lng - routeTarget.workerLng) * progress;

    L.polyline(
      [
        [currentLat, currentLng],
        [center.lat, center.lng],
      ],
      {
        color: '#10B981',
        weight: 4.5,
        opacity: 0.92,
        dashArray: '8 8',
      }
    ).addTo(routeLayer);

    const ustadIcon = L.divIcon({
      className: 'karachi-active-ustad-pin',
      iconSize: [48, 48],
      iconAnchor: [24, 24],
      html: `
        <div style="display:flex;flex-direction:column;align-items:center;">
          <div style="width:42px;height:42px;border-radius:9999px;background:#10B981;border:3px solid ${isDark ? '#090D16' : '#FFFFFF'};display:flex;align-items:center;justify-content:center;color:#05140E;box-shadow:0 10px 26px rgba(16,185,129,0.48);">
            <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polygon points="3 11 22 2 13 21 11 13 3 11"/></svg>
          </div>
          <div style="margin-top:4px;padding:2px 9px;border-radius:9999px;background:${isDark ? '#090D16' : '#09090B'};border:1px solid #10B981;color:#A7F3D0;font-size:10px;font-weight:700;white-space:nowrap;">${routeTarget.workerName}${routeTarget.isLiveGps ? ' · LIVE GPS' : ''}</div>
        </div>
      `,
    });

    L.marker([currentLat, currentLng], { icon: ustadIcon }).addTo(routeLayer);

    const bounds = L.latLngBounds([
      [currentLat, currentLng],
      [center.lat, center.lng],
    ]);
    map.fitBounds(bounds, { padding: [55, 55], maxZoom: 15 });
  }, [routeTarget, center.lat, center.lng, isDark]);

  return (
    <div
      data-testid="karachi-radar-map"
      className={`relative w-full overflow-hidden bg-[#F3F4F6] dark:bg-[#090D16] ${
        fullBleed
          ? 'h-full w-full'
          : 'rounded-3xl border border-zinc-900/10 dark:border-white/10 shadow-xl shadow-zinc-900/5 dark:shadow-black/40'
      } ${className}`}
    >
      <div ref={containerRef} className="w-full h-full z-0" />

      {!fullBleed && (
        <div className="pointer-events-none absolute bottom-3 left-3 z-[400] rounded-full liquid-glass px-3.5 py-1.5 text-xs text-zinc-800 dark:text-slate-200 flex items-center gap-2">
          <span className="font-semibold text-emerald-700 dark:text-emerald-400">
            {lang === 'ur' ? center.nameUr : center.nameEn}
          </span>
          <span aria-hidden="true" className="text-zinc-400 dark:text-slate-600">
            ·
          </span>
          <span className="font-mono-num text-zinc-600 dark:text-slate-400">
            {center.lat.toFixed(4)}°N, {center.lng.toFixed(4)}°E
          </span>
        </div>
      )}
    </div>
  );
}
