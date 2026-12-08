import type { Metadata, Viewport } from 'next';
import { ExtensionErrorGuard } from '@/components/ExtensionErrorGuard';
import './globals.css';

export const metadata: Metadata = {
  title: 'UstadPlace (استاد پلیس) — Home Repair & Zero-Commission Ustad Apps',
  description:
    'Trusted CNIC-verified home repair across Pakistan. Speak in Urdu voice notes, compare live PKR bids on the UstadPlace app, and earn 100% cash on UstadPlace Pro.',
  metadataBase: new URL('https://ustadplace.com'),
  openGraph: {
    title: 'UstadPlace — Trusted Home Repair Apps Across Pakistan',
    description:
      'Download UstadPlace for Customers (Rs. 0 fee) or UstadPlace Pro for Technicians (0% commission).',
    url: 'https://ustadplace.com',
    siteName: 'UstadPlace',
    type: 'website',
  },
};

export const viewport: Viewport = {
  width: 'device-width',
  initialScale: 1,
  viewportFit: 'cover',
  themeColor: '#09090B',
};

const EXTENSION_GUARD_SCRIPT = `
(function(){
  function isExtNoise(msg, src){
    var s = String(msg||'') + ' ' + String(src||'');
    return s.indexOf('chrome-extension://') !== -1 || s.indexOf('moz-extension://') !== -1 || s.indexOf('Failed to connect to MetaMask') !== -1;
  }
  window.addEventListener('unhandledrejection', function(e){
    var r = e && e.reason;
    var msg = typeof r === 'string' ? r : (r && r.message ? r.message : String(r||''));
    var stk = r && r.stack ? r.stack : '';
    if(isExtNoise(msg, stk)){ e.preventDefault(); e.stopImmediatePropagation(); }
  }, true);
  window.addEventListener('error', function(e){
    if(e && isExtNoise(e.message, e.filename)){ e.preventDefault(); e.stopImmediatePropagation(); }
  }, true);
})();
`;

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: EXTENSION_GUARD_SCRIPT }} />
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link
          rel="preconnect"
          href="https://fonts.gstatic.com"
          crossOrigin="anonymous"
        />
        <link
          href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@500;700;800&family=Noto+Nastaliq+Urdu:wght@400;700&family=Noto+Sans+Arabic:wght@400;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap"
          rel="stylesheet"
        />
      </head>
      <body className="antialiased min-h-screen">
        <ExtensionErrorGuard />
        {children}
      </body>
    </html>
  );
}
