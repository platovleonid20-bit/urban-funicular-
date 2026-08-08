package com.sparkmessenger.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.sparkmessenger.AppState
import kotlinx.coroutines.launch

/** Настройки как в Telegram: профиль, уведомления, приватность, внешний вид. */
@Composable
fun SettingsScreen(state: AppState, darkTheme: Boolean, onToggleDark: (Boolean) -> Unit, onLogout: () -> Unit) {
    val prefs = remember { state.prefs() }
    var notif by remember { mutableStateOf(prefs.getBoolean("notif", true)) }
    var editProfile by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val me = state.me

    Column(
        Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)
            .verticalScroll(rememberScrollState())
    ) {
        // ===== Профиль =====
        me?.let {
            Row(
                Modifier.fillMaxWidth().clickable { editProfile = true }
                    .background(MaterialTheme.colorScheme.surface)
                    .padding(horizontal = 16.dp, vertical = 18.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Avatar(it.username, it.displayName, size = 64.dp)
                Spacer(Modifier.width(16.dp))
                Column(Modifier.weight(1f)) {
                    Text(it.displayName, fontSize = 20.sp, fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.onBackground)
                    Text("@${it.username}", fontSize = 14.sp, color = MaterialTheme.colorScheme.primary)
                    if (it.bio.isNotBlank()) {
                        Text(it.bio, fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
                Icon(Icons.Filled.ChevronRight, contentDescription = "Изменить профиль",
                    tint = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
        HorizontalDivider(color = MaterialTheme.colorScheme.outline)

        // ===== Группы настроек =====
        SettingsGroup {
            SettingsRow("🔔", "Уведомления", "Звук и оповещения о сообщениях") {
                Switch(
                    checked = notif,
                    onCheckedChange = { notif = it; prefs.edit().putBoolean("notif", it).apply() }
                )
            }
        }

        SettingsGroup {
            SettingsRow("🕐", "Последний визит", "Кто видит, когда вы были в сети") { Text("Все", color = Spark, fontSize = 14.sp) }
            SettingsRow("📖", "О себе", "Кто видит ваш био") { Text("Все", color = Spark, fontSize = 14.sp) }
            SettingsRow("👤", "Аватар", "Кто видит ваш аватар") { Text("Все", color = Spark, fontSize = 14.sp) }
        }

        SettingsGroup {
            SettingsRow("🌙", "Тёмная тема", "Оформление приложения") {
                Switch(checked = darkTheme, onCheckedChange = onToggleDark)
            }
        }

        SettingsGroup {
            SettingsRow("🗑", "Очистить переписки", "Удалить все сообщения с устройства") {
                TextButton(onClick = {
                    scope.launch {
                        state.clearLocalMessages()
                    }
                }) { Text("Очистить", color = MaterialTheme.colorScheme.error) }
            }
        }

        SettingsGroup {
            SettingsRow("ℹ️", "Версия", "SparkMessenger 1.0 (Android)") { }
            SettingsRow("🌐", "Сервер", state.serverUrl) {
                TextButton(onClick = { /* смена сервера на экране входа */ }) {
                    Text("${if (state.wsConnected) "● онлайн" else "○ офлайн"}", fontSize = 13.sp,
                        color = if (state.wsConnected) OnlineGreen else MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
            SettingsRow("🤖", "Ассистент Jarvis", "Встроенный агент со скиллами") {
                Text("13 скиллов", color = Spark, fontSize = 14.sp)
            }
        }

        Spacer(Modifier.height(20.dp))
        Button(
            onClick = onLogout,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp).height(50.dp),
            shape = RoundedCornerShape(14.dp),
            colors = ButtonDefaults.buttonColors(
                containerColor = MaterialTheme.colorScheme.errorContainer,
                contentColor = MaterialTheme.colorScheme.error
            )
        ) { Text("Выйти", fontWeight = FontWeight.SemiBold) }
        Spacer(Modifier.height(32.dp))
    }

    if (editProfile) {
        EditProfileDialog(state, me?.displayName ?: "", me?.bio ?: "") { editProfile = false }
    }
}

@Composable
private fun SettingsGroup(content: @Composable ColumnScope.() -> Unit) {
    Column(
        Modifier.fillMaxWidth().padding(vertical = 4.dp)
            .background(MaterialTheme.colorScheme.surface)
    ) {
        content()
    }
    HorizontalDivider(color = MaterialTheme.colorScheme.outline, thickness = 6.dp)
}

@Composable
private fun SettingsRow(icon: String, title: String, subtitle: String, trailing: @Composable () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clickable { }.padding(horizontal = 16.dp, vertical = 13.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(icon, fontSize = 20.sp)
        Spacer(Modifier.width(14.dp))
        Column(Modifier.weight(1f)) {
            Text(title, fontSize = 15.sp, fontWeight = FontWeight.Medium,
                color = MaterialTheme.colorScheme.onBackground)
            Text(subtitle, fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        Spacer(Modifier.width(10.dp))
        trailing()
    }
}

@Composable
private fun EditProfileDialog(state: AppState, currentName: String, currentBio: String, onDismiss: () -> Unit) {
    var name by remember { mutableStateOf(currentName) }
    var bio by remember { mutableStateOf(currentBio) }
    val scope = rememberCoroutineScope()

    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text("Профиль", fontWeight = FontWeight.Bold) },
        text = {
            Column {
                OutlinedTextField(value = name, onValueChange = { name = it.take(40) },
                    label = { Text("Имя") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Spacer(Modifier.height(10.dp))
                OutlinedTextField(value = bio, onValueChange = { bio = it.take(70) },
                    label = { Text("О себе") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Spacer(Modifier.height(8.dp))
                Text("Ник изменить нельзя — он уникален и привязан к аккаунту, как в Telegram.",
                    fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        },
        confirmButton = {
            TextButton(onClick = {
                scope.launch { state.updateProfile(name, bio) }
                onDismiss()
            }) { Text("Сохранить", color = Spark, fontWeight = FontWeight.SemiBold) }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Отмена") } }
    )
}
