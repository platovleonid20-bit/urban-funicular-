package com.sparkmessenger.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Детерминированный градиент аватара по нику (как цветные круги в Telegram). */
private val avatarPalette = listOf(
    listOf(Color(0xFF5B5BD6), Color(0xFF8B5CF6)),
    listOf(Color(0xFF0EA5E9), Color(0xFF6366F1)),
    listOf(Color(0xFFF59E0B), Color(0xFFEF4444)),
    listOf(Color(0xFF10B981), Color(0xFF0EA5E9)),
    listOf(Color(0xFFF43F5E), Color(0xFFF97316)),
    listOf(Color(0xFF8B5CF6), Color(0xFFEC4899)),
    listOf(Color(0xFF22C55E), Color(0xFF84CC16))
)

private fun avatarGradient(seed: String): List<Color> {
    val idx = (seed.hashCode().let { Math.floorMod(it, avatarPalette.size) })
    return avatarPalette[idx]
}

@Composable
fun Avatar(seed: String, name: String, size: Dp = 52.dp) {
    val initials = name.trim().take(2).uppercase()
    Box(
        Modifier.size(size).clip(CircleShape)
            .background(Brush.linearGradient(avatarGradient(seed))),
        contentAlignment = Alignment.Center
    ) {
        Text(initials, color = Color.White, fontWeight = FontWeight.Bold,
            fontSize = (size.value * 0.36f).sp)
    }
}

private val timeFmt = SimpleDateFormat("HH:mm", Locale("ru"))
private val dayFmt = SimpleDateFormat("dd.MM", Locale("ru"))

fun formatTime(ts: Long): String = timeFmt.format(Date(ts))

fun formatListTime(ts: Long): String = formatTime(ts)

fun formatDay(ts: Long): String = dayFmt.format(Date(ts))

@Composable
fun EmptyState(icon: String, title: String, subtitle: String) {
    Column(
        Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Text(icon, fontSize = 44.sp)
        Spacer(Modifier.height(12.dp))
        Text(title, fontSize = 17.sp, fontWeight = FontWeight.SemiBold,
            color = MaterialTheme.colorScheme.onBackground)
        Spacer(Modifier.height(6.dp))
        Text(subtitle, fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center)
    }
}
