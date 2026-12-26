package dev.span.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.graphics.Color

/** sRGB adaptations of HeroUI Native v1.1.2 semantic OKLCH design tokens. */
data class SpanColors(
    val background: Color, val foreground: Color, val surface: Color,
    val secondary: Color, val tertiary: Color, val overlay: Color,
    val muted: Color, val default: Color, val accent: Color, val accentForeground: Color,
    val success: Color, val warning: Color, val danger: Color,
    val border: Color, val separator: Color, val fill: Color, val segment: Color
)
fun spanColors(dark: Boolean): SpanColors = if (dark) SpanColors(
    Color(0xFF060607), Color(0xFFFCFCFC), Color(0xFF18181B), Color(0xFF232325),
    Color(0xFF262728), Color(0xFF18181B), Color(0xFF9F9FA9), Color(0xFF27272A),
    Color(0xFF0485F7), Color(0xFFFCFCFC), Color(0xFF17C964), Color(0xFFF7B750),
    Color(0xFFDB3B3E), Color(0xFF28282C), Color(0xFF47474B), Color(0xFFFCFCFC).copy(alpha=.09f), Color(0xFF46464C)
) else SpanColors(
    Color(0xFFF5F5F5), Color(0xFF18181B), Color.White, Color(0xFFEFEFF0),
    Color(0xFFEAEAEB), Color.White, Color(0xFF71717A), Color(0xFFEBEBEC),
    Color(0xFF0485F7), Color(0xFFFCFCFC), Color(0xFF17C964), Color(0xFFF5A524),
    Color(0xFFFF383C), Color(0xFFDEDEE0), Color(0xFFAAAAAD), Color(0xFF18181B).copy(alpha=.045f), Color.White
)
private val LocalSpanColors = staticCompositionLocalOf { spanColors(false) }
object SpanTheme { val colors: SpanColors @Composable get() = LocalSpanColors.current }
@Composable
fun SpanTheme(dark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    val c = spanColors(dark)
    val scheme = if (dark) darkColorScheme(primary=c.accent, onPrimary=c.accentForeground, background=c.background, onBackground=c.foreground, surface=c.surface, onSurface=c.foreground, error=c.danger, outline=c.border)
    else lightColorScheme(primary=c.accent, onPrimary=c.accentForeground, background=c.background, onBackground=c.foreground, surface=c.surface, onSurface=c.foreground, error=c.danger, outline=c.border)
    CompositionLocalProvider(LocalSpanColors provides c) { MaterialTheme(colorScheme=scheme, content=content) }
}
enum class SpanVariant { Primary, Secondary, Tertiary, Outline, Ghost, Danger, DangerSoft }
enum class SpanSize { Small, Medium, Large }
enum class SpanStatus { Default, Success, Warning, Danger }
internal fun SpanColors.status(status: SpanStatus): Color = when(status) {
    SpanStatus.Default -> accent; SpanStatus.Success -> success; SpanStatus.Warning -> warning; SpanStatus.Danger -> danger
}
