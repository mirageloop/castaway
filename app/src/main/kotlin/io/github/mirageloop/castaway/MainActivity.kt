package io.github.mirageloop.castaway

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import io.github.mirageloop.castaway.ui.CastawayTheme
import io.github.mirageloop.castaway.ui.HomeScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            CastawayTheme { HomeScreen() }
        }
    }
}
