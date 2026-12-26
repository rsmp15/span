package dev.span.ui

import androidx.compose.ui.graphics.Color
import org.junit.Assert.*
import org.junit.Test

class ThemeTest {
    @Test fun sharedAccentAndAccessibleForegroundTokens() {
        val light=spanColors(false);val dark=spanColors(true)
        assertEquals(Color(0xFF0485F7),light.accent)
        assertEquals(light.accent,dark.accent)
        assertNotEquals(light.background,dark.background)
        assertNotEquals(light.foreground,dark.foreground)
        assertEquals(Color(0xFF17C964),light.success)
    }
}
