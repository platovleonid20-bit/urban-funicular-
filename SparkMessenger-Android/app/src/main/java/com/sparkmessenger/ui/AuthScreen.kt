package com.sparkmessenger.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.sparkmessenger.AppState
import kotlinx.coroutines.launch

/** Вход/регистрация по уникальному нику (как @username в Telegram). */
@Composable
fun AuthScreen(state: AppState, onAuthed: () -> Unit) {
    var isRegister by remember { mutableStateOf(false) }
    var username by remember { mutableStateOf("") }
    var displayName by remember { mutableStateOf("") }
    var bio by remember { mutableStateOf("") }
    var showServer by remember { mutableStateOf(false) }
    var serverInput by remember { mutableStateOf(state.serverUrl) }
    val scope = rememberCoroutineScope()

    Surface(Modifier.fillMaxSize()) {
        Column(
            Modifier.fillMaxSize().padding(horizontal = 28.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Spacer(Modifier.height(64.dp))

            // Логотип
            Box(
                Modifier.size(88.dp).clip(CircleShape)
                    .background(Brush.linearGradient(listOf(SparkGradientStart, SparkGradientEnd))),
                contentAlignment = Alignment.Center
            ) {
                Text("⚡", fontSize = 40.sp)
            }
            Spacer(Modifier.height(16.dp))
            Text("SparkMessenger", fontSize = 26.sp, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onBackground)
            Text(
                "Реальный мессенджер: уникальный ник, живые люди, переписка в реальном времени",
                fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center, modifier = Modifier.padding(top = 6.dp, bottom = 32.dp)
            )

            // Переключатель Вход / Регистрация
            Row(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
                    .background(MaterialTheme.colorScheme.surfaceVariant).padding(4.dp)
            ) {
                TabChip("Вход", !isRegister) { isRegister = false }
                TabChip("Регистрация", isRegister) { isRegister = true }
            }
            Spacer(Modifier.height(20.dp))

            OutlinedTextField(
                value = username,
                onValueChange = { username = it.lowercase().filter { c -> c.isLetterOrDigit() || c == '_' }.take(24) },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("Ник @username") },
                placeholder = { Text("например, alex_2026") },
                singleLine = true,
                supportingText = { Text("3–24 символа: латиница, цифры, _", fontSize = 11.sp) },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Ascii)
            )
            if (isRegister) {
                Spacer(Modifier.height(12.dp))
                OutlinedTextField(
                    value = displayName,
                    onValueChange = { displayName = it.take(40) },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text("Имя") },
                    singleLine = true
                )
                Spacer(Modifier.height(12.dp))
                OutlinedTextField(
                    value = bio,
                    onValueChange = { bio = it.take(70) },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text("О себе (необязательно)") },
                    singleLine = true
                )
            }

            state.error?.let {
                Spacer(Modifier.height(12.dp))
                Text(it, color = MaterialTheme.colorScheme.error, fontSize = 13.sp, textAlign = TextAlign.Center)
            }

            Spacer(Modifier.height(24.dp))
            Button(
                onClick = {
                    scope.launch {
                        val ok = if (isRegister) state.register(username, displayName.ifBlank { username }, bio)
                        else state.login(username)
                        if (ok) onAuthed()
                    }
                },
                enabled = username.length >= 3 && !state.busy && (username.isNotEmpty()),
                modifier = Modifier.fillMaxWidth().height(52.dp),
                shape = RoundedCornerShape(16.dp)
            ) {
                Text(
                    if (state.busy) "Подключение…" else if (isRegister) "Создать аккаунт" else "Войти",
                    fontSize = 16.sp, fontWeight = FontWeight.SemiBold
                )
            }

            Spacer(Modifier.weight(1f))

            // Расширяемая настройка сервера
            if (showServer) {
                OutlinedTextField(
                    value = serverInput,
                    onValueChange = { serverInput = it },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text("Адрес сервера") },
                    placeholder = { Text("http://192.168.0.10:8080") },
                    singleLine = true
                )
                Spacer(Modifier.height(8.dp))
            }
            Text(
                if (showServer) "Скрыть" else "Сервер ⚙",
                fontSize = 13.sp,
                color = MaterialTheme.colorScheme.primary,
                modifier = Modifier.clickable {
                    if (showServer) state.changeServerUrl(serverInput)
                    showServer = !showServer
                }.padding(8.dp)
            )
            Spacer(Modifier.height(16.dp))
        }
    }
}

@Composable
private fun RowScope.TabChip(text: String, selected: Boolean, onClick: () -> Unit) {
    Box(
        Modifier.weight(1f).clip(RoundedCornerShape(11.dp))
            .background(if (selected) MaterialTheme.colorScheme.surface else Color.Transparent)
            .clickable { onClick() }.padding(vertical = 10.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(text, fontSize = 14.sp, fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
            color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant)
    }
}
