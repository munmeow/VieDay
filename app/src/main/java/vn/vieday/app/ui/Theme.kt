package vn.vieday.app.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val dark = darkColorScheme(
    primary = Color(0xFFA6D0FF), onPrimary = Color(0xFF102A43), primaryContainer = Color(0xFF203D5F),
    onPrimaryContainer = Color(0xFFD6E7FF), background = Color(0xFF101822), surface = Color(0xFF101822),
    surfaceVariant = Color(0xFF202D3D), onSurface = Color(0xFFE8EFF8), onSurfaceVariant = Color(0xFFB6C4D6),
    outline = Color(0xFF56687C), tertiary = Color(0xFF87D9B4), error = Color(0xFFFFA7A7)
)
private val light = lightColorScheme(
    primary = Color(0xFF285C91), onPrimary = Color.White, primaryContainer = Color(0xFFD7E8FF),
    onPrimaryContainer = Color(0xFF102A43), background = Color(0xFFF6F8FC), surface = Color(0xFFF6F8FC),
    surfaceVariant = Color(0xFFE5ECF5), onSurface = Color(0xFF14243A), onSurfaceVariant = Color(0xFF485A70),
    outline = Color(0xFF74869C), tertiary = Color(0xFF19754C), error = Color(0xFFB42324)
)

@Composable
fun VieTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = if (isSystemInDarkTheme()) dark else light, content = content)
}
