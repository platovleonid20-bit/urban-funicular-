package com.sparkmessenger.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.sparkmessenger.AppState
import com.sparkmessenger.net.RMessage

/** Список реальных чатов: только люди из контактов, с которыми была переписка. */
@Composable
fun ChatsScreen(state: AppState, onOpenChat: (String) -> Unit) {
    val contacts = state.contacts
    val chats = contacts.filter { c -> !state.messagesByPeer[c.username].isNullOrEmpty() }
        .sortedByDescending { c -> state.messagesByPeer[c.username]?.lastOrNull()?.ts ?: 0L }

    if (contacts.isEmpty()) {
        EmptyState("👥", "Пока никого нет",
            "На вкладке «Контакты» добавьте человека по его нику —\nи вы сможете переписываться в реальном времени")
        return
    }

    LazyColumn(Modifier.fillMaxSize()) {
        items(chats, key = { it.username }) { c ->
            val msgs = state.messagesByPeer[c.username] ?: emptyList<RMessage>()
            val last = msgs.lastOrNull()
            val unread = state.unread[c.username] ?: 0
            ChatRow(
                name = c.displayName,
                username = c.username,
                online = c.online,
                preview = last?.takeIf { it.from == state.me?.username }?.let { "Вы: ${it.text}" } ?: last?.text,
                time = last?.ts,
                unread = unread,
                onClick = { onOpenChat(c.username) }
            )
            HorizontalDivider(color = MaterialTheme.colorScheme.outline, thickness = 0.5.dp)
        }
        item {
            Spacer(Modifier.height(24.dp))
            Text(
                "Чтобы начать новый чат — откройте «Контакты» и напишите первому другу.",
                fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(horizontal = 32.dp, vertical = 8.dp)
            )
        }
    }
}

@Composable
private fun ChatRow(
    name: String,
    username: String,
    online: Boolean,
    preview: String?,
    time: Long?,
    unread: Int,
    onClick: () -> Unit
) {
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box {
            Avatar(username, name, size = 52.dp)
            if (online) {
                Box(
                    Modifier.size(13.dp).clip(CircleShape).background(OnlineGreen)
                        .align(Alignment.BottomEnd)
                )
            }
        }
        Spacer(Modifier.width(14.dp))
        Column(Modifier.weight(1f)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(name, fontWeight = FontWeight.SemiBold, fontSize = 16.sp,
                    color = MaterialTheme.colorScheme.onBackground, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Spacer(Modifier.width(6.dp))
                Text("@$username", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
            }
            Spacer(Modifier.height(3.dp))
            Text(
                preview ?: "Напишите первым сообщение",
                fontSize = 14.sp,
                color = if (unread > 0) MaterialTheme.colorScheme.onBackground else MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1, overflow = TextOverflow.Ellipsis
            )
        }
        Spacer(Modifier.width(10.dp))
        Column(horizontalAlignment = Alignment.End) {
            if (time != null) Text(formatListTime(time), fontSize = 12.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant)
            if (unread > 0) {
                Spacer(Modifier.height(6.dp))
                Box(Modifier.size(width = 22.dp, height = 22.dp).clip(CircleShape)
                    .background(Spark), contentAlignment = Alignment.Center) {
                    Text("$unread", color = Color.White, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}
