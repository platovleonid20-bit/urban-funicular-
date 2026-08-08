package com.sparkmessenger.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Send
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.sparkmessenger.AppState
import com.sparkmessenger.net.RMessage
import com.sparkmessenger.net.RUser
import kotlinx.coroutines.launch
import java.util.Calendar

/** Переписка с реальным человеком: пузыри, статусы, даты, онлайн. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ChatScreen(state: AppState, peerUsername: String, onBack: () -> Unit) {
    val peer = state.contacts.firstOrNull { it.username == peerUsername }
        ?: RUser(username = peerUsername, displayName = peerUsername)
    val messages = state.messagesByPeer[peerUsername] ?: emptyList()
    val listState = rememberLazyListState()
    val scope = rememberCoroutineScope()
    val keyboard = LocalSoftwareKeyboardController.current

    LaunchedEffect(peerUsername) {
        state.openChat(peerUsername)
        if (state.messagesByPeer[peerUsername].isNullOrEmpty()) state.loadHistory(peerUsername)
    }
    DisposableEffect(Unit) { onDispose { state.closeChat() } }

    LaunchedEffect(messages.size) {
        if (messages.isNotEmpty()) listState.scrollToItem(0)
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Avatar(peer.username, peer.displayName, size = 36.dp)
                        Spacer(Modifier.width(10.dp))
                        Column {
                            Text(peer.displayName, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                            Text(
                                if (peer.online) "в сети" else "был(а) недавно",
                                fontSize = 12.sp,
                                color = if (peer.online) OnlineGreen else MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Назад")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surface
                )
            )
        },
        bottomBar = {
            MessageInput(
                onSend = { text ->
                    state.sendMessage(peerUsername, text)
                    keyboard?.hide()
                }
            )
        }
    ) { padding ->
        LazyColumn(
            state = listState,
            modifier = Modifier.fillMaxSize().padding(padding).background(MaterialTheme.colorScheme.background),
            contentPadding = PaddingValues(horizontal = 12.dp, vertical = 10.dp),
            reverseLayout = true
        ) {
            itemsIndexed(messages.reversed()) { index, msg ->
                val idx = messages.size - 1 - index
                val prev = messages.getOrNull(idx + 1)
                if (prev == null || !sameDay(prev.ts, msg.ts)) {
                    DayDivider(msg.ts)
                }
                MessageBubble(
                    msg = msg,
                    isMine = msg.from == state.me?.username
                )
            }
            item { Spacer(Modifier.height(4.dp)) }
        }
    }
}

private fun sameDay(a: Long, b: Long): Boolean {
    val ca = Calendar.getInstance().apply { timeInMillis = a }
    val cb = Calendar.getInstance().apply { timeInMillis = b }
    return ca.get(Calendar.YEAR) == cb.get(Calendar.YEAR) &&
        ca.get(Calendar.DAY_OF_YEAR) == cb.get(Calendar.DAY_OF_YEAR)
}

@Composable
private fun DayDivider(ts: Long) {
    Box(Modifier.fillMaxWidth().padding(vertical = 8.dp), contentAlignment = Alignment.Center) {
        Text(
            formatDay(ts),
            fontSize = 12.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.clip(RoundedCornerShape(10.dp))
                .background(MaterialTheme.colorScheme.surfaceVariant)
                .padding(horizontal = 10.dp, vertical = 4.dp)
        )
    }
}

@Composable
private fun MessageBubble(msg: RMessage, isMine: Boolean) {
    val shape = if (isMine) RoundedCornerShape(18.dp, 18.dp, 4.dp, 18.dp)
    else RoundedCornerShape(18.dp, 18.dp, 18.dp, 4.dp)
    val bg = if (isMine) {
        Brush.linearGradient(listOf(SparkGradientStart, SparkGradientEnd))
    } else {
        Brush.linearGradient(listOf(MaterialTheme.colorScheme.surfaceVariant, MaterialTheme.colorScheme.surfaceVariant))
    }
    val textColor = if (isMine) Color.White else MaterialTheme.colorScheme.onSurface

    Row(
        Modifier.fillMaxWidth().padding(vertical = 2.dp),
        horizontalArrangement = if (isMine) Arrangement.End else Arrangement.Start
    ) {
        Column(Modifier.widthIn(max = 288.dp)) {
            Text(
                msg.text,
                fontSize = 15.sp,
                color = textColor,
                lineHeight = 20.sp,
                modifier = Modifier.clip(shape).background(bg).padding(horizontal = 14.dp, vertical = 9.dp)
            )
            Box(Modifier.fillMaxWidth().padding(top = 1.dp, start = 8.dp, end = 8.dp)) {
                Text(
                    "${formatTime(msg.ts)}  ${if (isMine) statusIcon(msg.status) else ""}",
                    fontSize = 10.5.sp,
                    color = if (isMine) Color(0xFFB9B9E8) else MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = if (isMine) TextAlign.End else TextAlign.Start,
                    modifier = Modifier.align(if (isMine) Alignment.CenterEnd else Alignment.CenterStart)
                )
            }
        }
    }
}

/** Галочки статусов: ✓ — отправлено, ✓✓ — доставлено, ✓✓ (синие) — прочитано. */
private fun statusIcon(status: String): String = when (status) {
    "read" -> "✓✓"
    else -> "✓✓"
}

@Composable
private fun MessageInput(onSend: (String) -> Unit) {
    var text by remember { mutableStateOf("") }
    Surface(color = MaterialTheme.colorScheme.surface, shadowElevation = 8.dp) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            OutlinedTextField(
                value = text,
                onValueChange = { text = it },
                modifier = Modifier.weight(1f),
                placeholder = { Text("Сообщение…") },
                maxLines = 4,
                shape = RoundedCornerShape(24.dp),
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                keyboardActions = KeyboardActions(onSend = {
                    if (text.isNotBlank()) { onSend(text); text = "" }
                })
            )
            Spacer(Modifier.width(10.dp))
            IconButton(
                onClick = { if (text.isNotBlank()) { onSend(text); text = "" } },
                modifier = Modifier.size(46.dp).clip(CircleShape).background(Spark),
                enabled = text.isNotBlank()
            ) {
                Icon(Icons.Filled.Send, contentDescription = "Отправить", tint = Color.White)
            }
        }
    }
}
