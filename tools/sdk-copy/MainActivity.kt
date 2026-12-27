package dev.span.catalog

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag

class MainActivity : ComponentActivity() {
    var selection by mutableStateOf("none")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            Box(Modifier.safeDrawingPadding()) {
                // No catalog Column or fixed dimensions to conceal a broken copy.
                Box(Modifier.testTag("copy-root:$selection")) {
                    when (selection) {
// CASES
                        "none" -> Unit
                        else -> error("Unknown copy: $selection")
                    }
                }
            }
        }
    }
}
