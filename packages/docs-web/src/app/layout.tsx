import type {ReactNode} from "react";
import "../styles.css";
import "../landing.css";
export const metadata = {title:"Span · Component documentation",description:"Span UI components for Flutter, SwiftUI and Kotlin Compose"};
export default function RootLayout({children}:{children:ReactNode}) {return <html lang="en" className="dark" data-theme="dark" suppressHydrationWarning><head><link rel="preload" href="/fonts/geist-sans.woff2" as="font" type="font/woff2" crossOrigin="anonymous"/></head><body>{children}</body></html>;}
