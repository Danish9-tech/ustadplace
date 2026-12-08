'use client';

import React, { useState } from 'react';
import { motion } from 'motion/react';

/**
 * VengeanceUI-inspired Spotlight Card:
 * Tracks pointer coordinates to illuminate borders & card surface dynamically.
 */
export function SpotlightCard({
  children,
  className = '',
  spotlightColor = 'rgba(16, 185, 129, 0.20)',
}: {
  children: React.ReactNode;
  className?: string;
  spotlightColor?: string;
}) {
  const [pos, setPos] = useState({ x: 0, y: 0, opacity: 0 });

  return (
    <div
      onMouseMove={(e) => {
        const rect = e.currentTarget.getBoundingClientRect();
        setPos({
          x: e.clientX - rect.left,
          y: e.clientY - rect.top,
          opacity: 1,
        });
      }}
      onMouseLeave={() => setPos((prev) => ({ ...prev, opacity: 0 }))}
      className={`relative overflow-hidden ${className}`}
    >
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -inset-px transition-opacity duration-300"
        style={{
          opacity: pos.opacity,
          background: `radial-gradient(420px circle at ${pos.x}px ${pos.y}px, ${spotlightColor}, transparent 65%)`,
        }}
      />
      <div className="relative z-10 h-full">{children}</div>
    </div>
  );
}

/**
 * VengeanceUI-inspired Animated Border Beam:
 * Continuous glowing emerald/amber perimeter trace for highlighted cards.
 */
export function BorderBeamCard({
  children,
  className = '',
}: {
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <div className={`relative rounded-[32px] p-[1.5px] overflow-hidden ${className}`}>
      <motion.div
        aria-hidden="true"
        animate={{ rotate: 360 }}
        transition={{ duration: 7, repeat: Infinity, ease: 'linear' }}
        className="pointer-events-none absolute inset-[-120%] opacity-75"
        style={{
          background:
            'conic-gradient(from 0deg, transparent 0deg, transparent 220deg, #10B981 280deg, #F59E0B 320deg, transparent 360deg)',
        }}
      />
      <div className="relative z-10 rounded-[30.5px] h-full">{children}</div>
    </div>
  );
}

/**
 * VengeanceUI-inspired Infinite Smooth Horizontal Ticker / Marquee.
 */
export function FeatureMarquee({
  items,
}: {
  items: ReadonlyArray<{ label: string; badge: string }>;
}) {
  const doubled = [...items, ...items];
  return (
    <div className="relative w-full overflow-hidden py-3 border-y border-zinc-200/80 dark:border-white/10 bg-[#09090B] text-white">
      <motion.div
        animate={{ x: ['0%', '-50%'] }}
        transition={{ duration: 28, repeat: Infinity, ease: 'linear' }}
        className="flex items-center gap-6 whitespace-nowrap w-max"
      >
        {doubled.map((item, idx) => (
          <div
            key={`${item.label}-${idx}`}
            className="inline-flex items-center gap-2.5 px-4 py-1.5 rounded-full bg-white/5 border border-white/10 text-xs font-bold"
          >
            <span className="px-2 py-0.5 rounded-full bg-emerald-500/20 text-emerald-300 font-mono-num text-[10px]">
              {item.badge}
            </span>
            <span className="text-slate-200">{item.label}</span>
          </div>
        ))}
      </motion.div>
    </div>
  );
}
