// The app's look: Material's own, for now.
package dev.stack

import android.content.res.Configuration
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.key
import androidx.compose.ui.platform.LocalConfiguration

/**
 * The app in Material's light or dark color scheme, as the appearance says: dark, light, or as the system is
 * (system). Not the system's dynamic colors, so it's drawn the same on every device. The app's own themes (.theme)
 * aren't drawn yet. A dark app is dark everywhere inside, isSystemInDarkTheme() too, and the system's own
 * appearance is left as it is.
 */
@Composable
fun AppTheme(appearance: String, content: @Composable () -> Unit) {
    val dark = when (appearance) {
        "dark" -> true
        "light" -> false
        else -> isSystemInDarkTheme()
    }
    val configuration = Configuration(LocalConfiguration.current).apply {
        uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
            if (dark) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
    }
    // drawn anew in the other, as an activity is when the system's appearance changes: a split view's panes keep
    // what they drew otherwise
    key(dark) {
        CompositionLocalProvider(LocalConfiguration provides configuration) {
            MaterialTheme(colorScheme = if (dark) darkColorScheme() else lightColorScheme(), content = content)
        }
    }
}
