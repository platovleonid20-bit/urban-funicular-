package com.sparkmessenger.ui

import android.content.Context
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Key
import androidx.compose.material.icons.filled.Send
import androidx.compose.material.icons.filled.Tune
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.sparkmessenger.jarvis.JarvisAgent
import com.sparkmessenger.jarvis.LLMMessage
import com.sparkmessenger.jarvis.SkillRegistry
import kotlinx.coroutines.launch

private data class JarvisChatItem(val role: String, val text: String)

/** Ассистент Jarvis: встроенный агент со скиллами (не контакт, не бот-собеседник). */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun JarvisScreen(agent: JarvisAgent, onBack: () -> Unit) {
    var history by remember { mutableStateOf(listOf(
        JarvisChatItem("jarvis", "Привет! Я Jarvis — твой ассистент.\nНайду сообщение, сделаю резюме, напомню, переведу, помогу с настройками приватности. Спроси что угодно!")
    )) }
    var input by remember { mutableStateOf("") }
    var suggestions by remember { mutableStateOf(listOf("Найди про встречу", "Сделай резюме чата", "Напомни завтра в 10:00")) }
    var showSkills by remember { mutableStateOf(false) }
    var showKeyDialog by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val listState = rememberLazyListState()

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(Modifier.size(36.dp).clip(CircleShape).background(Spark), contentAlignment = Alignment.Center) {
                            Text("🤖", fontSize = 18.sp)
                        }
                        Spacer(Modifier.width(10.dp))
                        Column {
                            Text("Jarvis", fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                            Text("ассистент · офлайн-скиллы", fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Назад") }
                },
                actions = {
                    IconButton(onClick = { showKeyDialog = true }) {
                        Icon(Icons.Filled.Key, contentDescription = "LLM-ключ",
                            tint = if (agent.llm.isConfigured) Spark else MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    IconButton(onClick = { showSkills = true }) {
                        Icon(Icons.Filled.Tune, contentDescription = "Скиллы")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = MaterialTheme.colorScheme.surface)
            )
        },
        bottomBar = {
            Surface(color = MaterialTheme.colorScheme.surface, shadowElevation = 8.dp) {
                Column(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp)) {
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        items(suggestions) { s ->
                            SuggestionChip(s) {
                                input = s
                                sendJarvis(s, history, agent, scope) { newHistory, newSug ->
                                    history = newHistory; suggestions = newSug
                                }
                                input = ""
                            }
                        }
                    }
                    Spacer(Modifier.height(6.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        OutlinedTextField(
                            value = input,
                            onValueChange = { input = it },
                            modifier = Modifier.weight(1f),
                            placeholder = { Text("Спросите Jarvis…") },
                            maxLines = 4,
                            shape = RoundedCornerShape(24.dp),
                            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                            keyboardActions = KeyboardActions(onSend = {
                                if (input.isNotBlank()) {
                                    sendJarvis(input, history, agent, scope) { newHistory, newSug ->
                                        history = newHistory; suggestions = newSug
                                    }
                                    input = ""
                                }
                            })
                        )
                        Spacer(Modifier.width(10.dp))
                        IconButton(
                            onClick = {
                                if (input.isNotBlank()) {
                                    sendJarvis(input, history, agent, scope) { newHistory, newSug ->
                                        history = newHistory; suggestions = newSug
                                    }
                                    input = ""
                                }
                            },
                            modifier = Modifier.size(46.dp).clip(CircleShape).background(Spark)
                        ) {
                            Icon(Icons.Filled.Send, contentDescription = "Отправить", tint = Color.White)
                        }
                    }
                }
            }
        }
    ) { padding ->
        LazyColumn(
            state = listState,
            modifier = Modifier.fillMaxSize().padding(padding),
            contentPadding = PaddingValues(12.dp),
            reverseLayout = true
        ) {
            items(history.reversed()) { item ->
                JarvisBubble(item, agent)
            }
        }
    }

    if (showSkills) SkillsSheet(agent) { showSkills = false }
    if (showKeyDialog) LlmKeyDialog(agent) { showKeyDialog = false }
}

private fun sendJarvis(
    raw: String,
    history: List<JarvisChatItem>,
    agent: JarvisAgent,
    scope: kotlinx.coroutines.CoroutineScope,
    onResult: (List<JarvisChatItem>, List<String>) -> Unit
) {
    val userMsg = JarvisChatItem("user", raw)
    val llmHistory = history
        .filter { it.role == "user" || it.role == "jarvis" }
        .map { LLMMessage(if (it.role == "user") "user" else "assistant", it.text) }
        .takeLast(12)
    scope.launch {
        val resp = agent.respond(raw, llmHistory)
        val newHistory = history + userMsg + JarvisChatItem("jarvis", resp.text)
        onResult(newHistory, resp.suggestions)
    }
}

@Composable
private fun JarvisBubble(item: JarvisChatItem, agent: JarvisAgent) {
    val isMine = item.role == "user"
    val shape = if (isMine) RoundedCornerShape(18.dp, 18.dp, 4.dp, 18.dp)
    else RoundedCornerShape(18.dp, 18.dp, 18.dp, 4.dp)
    val bg = if (isMine) androidx.compose.ui.graphics.Brush.linearGradient(listOf(SparkGradientStart, SparkGradientEnd))
    else androidx.compose.ui.graphics.Brush.linearGradient(listOf(MaterialTheme.colorScheme.surfaceVariant, MaterialTheme.colorScheme.surfaceVariant))

    Column(Modifier.fillMaxWidth().padding(vertical = 3.dp), horizontalAlignment = if (isMine) Alignment.End else Alignment.Start) {
        Text(
            item.text,
            fontSize = 15.sp,
            lineHeight = 20.sp,
            color = if (isMine) Color.White else MaterialTheme.colorScheme.onSurface,
            modifier = Modifier.clip(shape).background(bg).padding(horizontal = 14.dp, vertical = 9.dp).widthIn(max = 300.dp)
        )
        if (!isMine) {
            val pending = agent.agentContext.pendingConfirmation
            if (pending != null) {
                Spacer(Modifier.height(6.dp))
                TextButton(onClick = {
                    pending.apply()
                    agent.agentContext.pendingConfirmation = null
                }, modifier = Modifier.clip(RoundedCornerShape(12.dp)).background(MaterialTheme.colorScheme.primaryContainer)) {
                    Text("Подтвердить: ${pending.summary}", color = MaterialTheme.colorScheme.primary, fontSize = 13.sp)
                }
            }
        }
    }
}

@Composable
private fun SuggestionChip(text: String, onClick: () -> Unit) {
    Text(
        text,
        fontSize = 13.sp,
        color = Spark,
        modifier = Modifier.clip(RoundedCornerShape(16.dp))
            .background(MaterialTheme.colorScheme.primaryContainer)
            .clickable(onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 7.dp)
    )
}

/** F33: экран скиллов — вкл/выкл, счётчики, очистка памяти. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun SkillsSheet(agent: JarvisAgent, onDismiss: () -> Unit) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val memory = agent.agentContext.memory
    var refresh by remember { mutableStateOf(0) }
    val skills = SkillRegistry.makeDefault(context).allSkills

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(Modifier.padding(horizontal = 16.dp).padding(bottom = 32.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("Скиллы Jarvis", fontSize = 18.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                TextButton(onClick = { memory.clearFacts(); refresh++ }) {
                    Text("Очистить память", color = MaterialTheme.colorScheme.error, fontSize = 13.sp)
                }
            }
            Text("${memory.allFacts().size} фактов в памяти · ${skills.size} скиллов",
                fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Spacer(Modifier.height(8.dp))
            LazyColumn(Modifier.heightIn(max = 420.dp)) {
                items(skills, key = { it.id }) { skill ->
                    val enabled = SkillRegistry.isEnabled(context, skill.id)
                    val count = memory.usageCountFor(skill.id)
                    Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(skill.icon, fontSize = 22.sp)
                        Spacer(Modifier.width(12.dp))
                        Column(Modifier.weight(1f)) {
                            Text(skill.title, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
                            Text(skill.summary, fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            Text("вызовов: $count", fontSize = 11.sp, color = Spark)
                        }
                        Switch(checked = enabled, onCheckedChange = {
                            SkillRegistry.setEnabled(context, skill.id, it); refresh++
                        })
                    }
                }
            }
        }
    }
}

/** F01: ввод API-ключа LLM (хранится в памяти процесса; для прода — Keystore). */
@Composable
private fun LlmKeyDialog(agent: JarvisAgent, onDismiss: () -> Unit) {
    var key by remember { mutableStateOf(agent.llm.apiKey ?: "") }
    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text("LLM-ключ", fontWeight = FontWeight.Bold) },
        text = {
            Column {
                Text("Вставьте OpenAI-совместимый API-ключ, чтобы Jarvis отвечал умными ответами на нестандартные вопросы. Без ключа работает офлайн-режим (13 скиллов).",
                    fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                Spacer(Modifier.height(12.dp))
                OutlinedTextField(value = key, onValueChange = { key = it },
                    label = { Text("sk-…") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            }
        },
        confirmButton = {
            TextButton(onClick = {
                key.trim().takeIf { it.isNotEmpty() }?.let { agent.llm.setKey(it) }
                onDismiss()
            }) {
                Text("Сохранить", color = Spark, fontWeight = FontWeight.SemiBold)
            }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Отмена") } }
    )
}
