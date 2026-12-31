package io.github.ryanmwright.castkeeper

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import io.github.ryanmwright.castkeeper.ui.CastkeeperTheme
import io.github.ryanmwright.castkeeper.ui.HomeScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            CastkeeperTheme { HomeScreen() }
        }
    }
}
