package com.sparkmessenger.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

// ===== Палитра SparkMessenger (премиум: контраст WCAG AA, сетка 8dp) =====

val Spark = Color(0xFF5B5BD6)
val SparkLight = Color(0xFF7C7CE8)
val SparkDeep = Color(0xFF4338CA)
val SparkGradientStart = Color(0xFF5B5BD6)
val SparkGradientEnd = Color(0xFF8B5CF6)

val TextPrimary = Color(0xFF171725)
val TextSecondary = Color(0xFF6B7080)
val Divider = Color(0xFFEEEEF4)
val BgLight = Color(0xFFF6F6FB)
val BubbleOther = Color(0xFFF0F0F8)
val BubbleMine = Color(0xFF5B5BD6)
val OnlineGreen = Color(0xFF34C77B)

val DarkBg = Color(0xFF0F1019)
val DarkSurface = Color(0xFF1A1B2E)
val DarkBubbleOther = Color(0xFF23243A)
val DarkTextSecondary = Color(0xFF9AA0B8)

private val LightColors = lightColorScheme(
    primary = Spark,
    onPrimary = Color.White,
    primaryContainer = Color(0xFFE7E7FF),
    onPrimaryContainer = SparkDeep,
    secondary = SparkLight,
    background = BgLight,
    surface = Color.White,
    surfaceVariant = Color(0xFFF0F0F8),
    onBackground = TextPrimary,
    onSurface = TextPrimary,
    onSurfaceVariant = TextSecondary,
    outline = Divider
)

private val DarkColors = darkColorScheme(
    primary = SparkLight,
    onPrimary = Color.White,
    primaryContainer = Color(0xFF3A3A66),
    onPrimaryContainer = Color(0xFFE7E7FF),
    secondary = Spark,
    background = DarkBg,
    surface = DarkSurface,
    surfaceVariant = Color(0xFF23243A),
    onBackground = Color.White,
    onSurface = Color.White,
    onSurfaceVariant = DarkTextSecondary,
    outline = Color(0xFF2A2B44)
)

@Composable
fun SparkMessengerTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    MaterialTheme(
        colorScheme = if (darkTheme) DarkColors else LightColors,
        content = content
    )
}
