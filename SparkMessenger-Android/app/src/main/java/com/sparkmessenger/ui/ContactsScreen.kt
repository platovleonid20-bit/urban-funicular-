package com.sparkmessenger.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.sparkmessenger.AppState
import com.sparkmessenger.net.RUser
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Контакты: реальные люди, которых вы добавили по нику. */
@Composable
fun ContactsScreen(state: AppState, onOpenChat: (String) -> Unit) {
    var showAdd by remember { mutableStateOf(false) }

    Scaffold(
        floatingActionButton = {
            ExtendedFloatingActionButton(
                onClick = { showAdd = true },
                icon = { Icon(Icons.Filled.PersonAdd, contentDescription = null) },
                text = { Text("Добавить") },
                containerColor = Spark,
                contentColor = Color.White
            )
        }
    ) { padding ->
        Box(Modifier.fillMaxSize().padding(padding)) {
            if (state.contacts.isEmpty()) {
                EmptyState("🔍", "Нет контактов",
                    "Нажмите «Добавить» и введите ник человека —\nнапример @alex_2026. Ник уникален, как в Telegram")
            } else {
                LazyColumn(Modifier.fillMaxSize()) {
                    items(state.contacts, key = { it.username }) { c ->
                        ContactRow(c, onClick = { onOpenChat(c.username) })
                        HorizontalDivider(color = MaterialTheme.colorScheme.outline, thickness = 0.5.dp)
                    }
                }
            }
        }
    }

    if (showAdd) {
        AddContactDialog(state) { showAdd = false }
    }
}

@Composable
private fun ContactRow(c: RUser, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box {
            Avatar(c.username, c.displayName, size = 48.dp)
            if (c.online) {
                Box(Modifier.size(12.dp).clip(CircleShape).background(OnlineGreen).align(Alignment.BottomEnd))
            }
        }
        Spacer(Modifier.width(14.dp))
        Column(Modifier.weight(1f)) {
            Text(c.displayName, fontWeight = FontWeight.SemiBold, fontSize = 16.sp,
                color = MaterialTheme.colorScheme.onBackground)
            Text("@${c.username}" + if (c.bio.isNotBlank()) " — ${c.bio}" else "",
                fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1)
        }
        Text(if (c.online) "в сети" else "", fontSize = 12.sp, color = OnlineGreen)
    }
}

/** Диалог добавления: реальный поиск по нику (как в Telegram). */
@Composable
private fun AddContactDialog(state: AppState, onDismiss: () -> Unit) {
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<RUser>?>(null) }
    var searched by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    var feedback by remember { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()

    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text("Добавить контакт", fontWeight = FontWeight.Bold) },
        text = {
            Column {
                Text("Введите ник человека (без @). Он уникален и принадлежит только одному человеку.",
                    fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                Spacer(Modifier.height(12.dp))
                OutlinedTextField(
                    value = query,
                    onValueChange = { query = it.lowercase().filter { c -> c.isLetterOrDigit() || c == '_' }.take(24) },
                    label = { Text("@ник") },
                    singleLine = true,
                    keyboardOptions = androidx.compose.foundation.text.KeyboardOptions(keyboardType = androidx.compose.ui.text.input.KeyboardType.Ascii)
                )
                Spacer(Modifier.height(10.dp))
                Button(
                    onClick = {
                        scope.launch {
                            busy = true; searched = true; feedback = null
                            results = state.searchUsers(query)
                            if (results.isNullOrEmpty()) feedback = "Никого не нашли. Проверьте ник — он должен совпадать точно."
                            busy = false
                        }
                    },
                    enabled = query.length >= 3 && !busy,
                    modifier = Modifier.fillMaxWidth()
                ) { Text(if (busy) "Поиск…" else "Найти") }

                if (results != null && results!!.isNotEmpty()) {
                    Spacer(Modifier.height(12.dp))
                    results!!.forEach { r ->
                        Row(
                            Modifier.fillMaxWidth().padding(vertical = 6.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Avatar(r.username, r.displayName, size = 40.dp)
                            Spacer(Modifier.width(12.dp))
                            Column(Modifier.weight(1f)) {
                                Text(r.displayName, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
                                Text("@${r.username}", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            val isAdded = state.contacts.any { it.username == r.username }
                            if (isAdded) {
                                Text("добавлен", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            } else {
                                Button(onClick = {
                                    scope.launch {
                                        val ok = state.addContact(r.username)
                                        feedback = if (ok) "✅ ${r.displayName} добавлен(а)" else state.error
                                    }
                                }) { Text("+") }
                            }
                        }
                    }
                }

                feedback?.let {
                    Spacer(Modifier.height(10.dp))
                    Text(it, fontSize = 13.sp, color = MaterialTheme.colorScheme.primary)
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) { Text("Готово") }
        }
    )
}
