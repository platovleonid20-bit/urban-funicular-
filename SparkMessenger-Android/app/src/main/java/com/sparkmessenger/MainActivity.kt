package com.sparkmessenger

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Chat
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.SmartToy
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.sparkmessenger.jarvis.JarvisAgent
import com.sparkmessenger.ui.*

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            SparkMessengerTheme {
                AppRoot()
            }
        }
    }
}

private sealed class Screen {
    object Home : Screen()
    data class Chat(val peer: String) : Screen()
}

/** Корень приложения: авторизация → главный экран с навигацией. */
@Composable
private fun AppRoot() {
    val context = LocalContext.current
    val state = remember { AppState(context.applicationContext) }
    val agent = remember { JarvisAgent(context.applicationContext) }
    var darkTheme by rememberSaveable { mutableStateOf(false) }
    var screen by remember { mutableStateOf<Screen>(Screen.Home) }

    LaunchedEffect(Unit) { state.restoreSession() }

    SparkMessengerTheme(darkTheme = darkTheme) {
        when (val s = screen) {
            is Screen.Chat -> ChatScreen(state, s.peer, onBack = { screen = Screen.Home })
            else -> {
                if (state.token == null) {
                    AuthScreen(state, onAuthed = {})
                } else {
                    HomeScreen(state, agent, darkTheme, onToggleDark = { darkTheme = it },
                        onOpenChat = { peer -> screen = Screen.Chat(peer) },
                        onLogout = { state.logout() })
                }
            }
        }
    }
}

/** Главный экран: вкладки Чаты / Контакты / Ассистент / Настройки. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun HomeScreen(
    state: AppState,
    agent: JarvisAgent,
    darkTheme: Boolean,
    onToggleDark: (Boolean) -> Unit,
    onOpenChat: (String) -> Unit,
    onLogout: () -> Unit
) {
    var tab by rememberSaveable { mutableStateOf(0) }
    val me = state.me

    Scaffold(
        topBar = {
            CenterAlignedTopAppBar(
                title = {
                    Column(horizontalAlignment = androidx.compose.ui.Alignment.CenterHorizontally) {
                        Text(
                            when (tab) {
                                0 -> "Чаты"
                                1 -> "Контакты"
                                2 -> "Ассистент"
                                else -> "Настройки"
                            },
                            fontSize = 19.sp,
                            fontWeight = androidx.compose.ui.text.font.FontWeight.Bold
                        )
                        if (me != null) {
                            Text("@${me.username}", fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surface
                )
            )
        },
        bottomBar = {
            NavigationBar(containerColor = MaterialTheme.colorScheme.surface) {
                NavigationBarItem(
                    selected = tab == 0,
                    onClick = { tab = 0 },
                    icon = { Icon(Icons.Filled.Chat, contentDescription = "Чаты") },
                    label = { Text("Чаты", fontSize = 12.sp) }
                )
                NavigationBarItem(
                    selected = tab == 1,
                    onClick = { tab = 1 },
                    icon = { Icon(Icons.Filled.Person, contentDescription = "Контакты") },
                    label = { Text("Контакты", fontSize = 12.sp) }
                )
                NavigationBarItem(
                    selected = tab == 2,
                    onClick = { tab = 2 },
                    icon = {
                        BadgedBox(badge = {
                            if (state.unread.values.sum() > 0) {
                                Badge { Text("${state.unread.values.sum()}") }
                            }
                        }) {
                            Icon(Icons.Filled.SmartToy, contentDescription = "Ассистент")
                        }
                    },
                    label = { Text("Jarvis", fontSize = 12.sp) }
                )
                NavigationBarItem(
                    selected = tab == 3,
                    onClick = { tab = 3 },
                    icon = { Icon(Icons.Filled.Settings, contentDescription = "Настройки") },
                    label = { Text("Настройки", fontSize = 12.sp) }
                )
            }
        }
    ) { padding ->
        Box(Modifier.fillMaxSize().padding(padding)) {
            when (tab) {
                0 -> ChatsScreen(state, onOpenChat)
                1 -> ContactsScreen(state, onOpenChat)
                2 -> JarvisScreen(agent, onBack = { tab = 0 })
                else -> SettingsScreen(state, darkTheme, onToggleDark, onLogout)
            }
        }
    }
}
