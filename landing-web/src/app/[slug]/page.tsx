import Link from 'next/link';
import { notFound } from 'next/navigation';
import {
  ArrowLeft,
  CheckCircle2,
  HardHat,
  Radar,
  Smartphone,
} from 'lucide-react';
import { INFO_PAGES } from '@/lib/promoData';

export function generateStaticParams() {
  return Object.keys(INFO_PAGES).map((slug) => ({ slug }));
}

export default async function FooterSubPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const page = INFO_PAGES[slug];
  if (!page) {
    notFound();
  }

  return (
    <div className="min-h-screen bg-[#F8FAFC] dark:bg-[#09090B] text-zinc-950 dark:text-slate-100">
      <header className="sticky top-0 z-50 w-full bg-[#09090B]/95 backdrop-blur-xl border-b border-white/10 text-white">
        <div className="max-w-5xl mx-auto px-4 sm:px-8 h-16 flex items-center justify-between gap-4">
          <Link href="/" className="inline-flex items-center gap-2.5">
            <span className="w-8 h-8 rounded-xl bg-emerald-500 text-[#05140E] flex items-center justify-center">
              <Radar className="w-4 h-4" />
            </span>
            <span className="text-lg font-extrabold tracking-tight">
              UstadPlace · استاد پلیس
            </span>
          </Link>
          <Link
            href="/download"
            className="min-h-[40px] px-4 rounded-full bg-white text-[#09090B] text-xs font-extrabold inline-flex items-center"
          >
            Get the Apps
          </Link>
        </div>
      </header>

      <main className="max-w-5xl mx-auto px-4 sm:px-8 py-8 space-y-6">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <Link
            href="/"
            className="min-h-[42px] px-4 rounded-full bg-white dark:bg-white/10 border border-zinc-200 dark:border-white/10 text-sm font-bold inline-flex items-center gap-2"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>Back to Home</span>
          </Link>
        </div>

        <nav
          aria-label="Info Pages"
          className="flex items-center gap-2 overflow-x-auto no-scrollbar py-1"
        >
          {Object.values(INFO_PAGES).map((item) => {
            const active = item.slug === page.slug;
            return (
              <Link
                key={item.slug}
                href={`/${item.slug}`}
                className={`min-h-[38px] px-3.5 rounded-full text-xs font-bold whitespace-nowrap shrink-0 inline-flex items-center ${
                  active
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                    : 'bg-white dark:bg-white/10 border border-zinc-200 dark:border-white/10'
                }`}
              >
                {item.tabEn}
              </Link>
            );
          })}
        </nav>

        <article className="rounded-[32px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 space-y-6 shadow-sm">
          <div className="space-y-3 border-b border-zinc-200/80 dark:border-white/10 pb-6">
            <span className="inline-flex px-3 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-300 text-xs font-extrabold">
              {page.badgeEn}
            </span>
            <h1 className="text-2xl sm:text-4xl font-extrabold tracking-tight">
              {page.titleEn}
            </h1>
            <p className="text-sm sm:text-base text-zinc-600 dark:text-slate-300">
              {page.subtitleEn}
            </p>
            <p className="font-urdu text-sm text-zinc-500 dark:text-slate-400">
              {page.subtitleUr}
            </p>
          </div>

          <div className="space-y-4">
            {page.sections.map((sec) => (
              <section
                key={sec.headingEn}
                className="rounded-3xl bg-[#F8FAFC] dark:bg-white/5 border border-zinc-200/70 dark:border-white/10 p-5 sm:p-6 space-y-2.5"
              >
                <h2 className="text-lg font-extrabold">{sec.headingEn}</h2>
                <p className="text-sm text-zinc-700 dark:text-slate-300 leading-relaxed">
                  {sec.bodyEn}
                </p>
                <p className="font-urdu text-sm text-zinc-500 dark:text-slate-400">
                  {sec.bodyUr}
                </p>
                {sec.bulletsEn && (
                  <ul className="space-y-1.5 pt-1">
                    {sec.bulletsEn.map((b) => (
                      <li key={b} className="flex items-start gap-2 text-sm font-medium">
                        <CheckCircle2 className="w-4 h-4 text-emerald-500 shrink-0 mt-0.5" />
                        <span>{b}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </section>
            ))}
          </div>

          <div className="rounded-3xl bg-[#09090B] text-white p-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <p className="text-xs font-extrabold uppercase text-emerald-400">
                UstadPlace Mobile Apps
              </p>
              <p className="text-base font-extrabold mt-0.5">
                Get UstadPlace or UstadPlace Pro on Android &amp; iOS
              </p>
            </div>
            <div className="flex flex-wrap gap-2.5">
              <Link
                href="/download"
                className="min-h-[42px] px-4 rounded-full bg-emerald-500 text-[#05140E] text-xs font-extrabold inline-flex items-center gap-1.5"
              >
                <Smartphone className="w-4 h-4" />
                <span>UstadPlace</span>
              </Link>
              <Link
                href="/download"
                className="min-h-[42px] px-4 rounded-full bg-white text-[#09090B] text-xs font-extrabold inline-flex items-center gap-1.5"
              >
                <HardHat className="w-4 h-4 text-emerald-700" />
                <span>UstadPlace Pro</span>
              </Link>
            </div>
          </div>
        </article>
      </main>
    </div>
  );
}
