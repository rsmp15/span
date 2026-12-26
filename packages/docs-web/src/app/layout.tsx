import type {ReactNode} from "react";
import "../styles.css";
export const metadata = {title:"Span · Component documentation",description:"Span UI components for Flutter, SwiftUI and Kotlin Compose"};
export default function RootLayout({children}:{children:ReactNode}) {return <html lang="en" className="dark" data-theme="dark" suppressHydrationWarning><body>{children}</body></html>;}
