// A sidebar's row: a phone's list item, a tablet's navigation drawer item.
package dev.stack

import androidx.compose.foundation.clickable
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.NavigationDrawerItem
import androidx.compose.material3.adaptive.ExperimentalMaterial3AdaptiveApi
import androidx.compose.material3.adaptive.currentWindowAdaptiveInfo
import androidx.compose.material3.adaptive.layout.calculatePaneScaffoldDirective
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

/**
 * A link in a sidebar. Where there's room for one pane, as on a phone, the list is a screen of its own, and its
 * rows are list items with a chevron, going to their page; beside the page, as on a tablet, they're navigation
 * drawer items, the shown page's selected.
 */
@OptIn(ExperimentalMaterial3AdaptiveApi::class)
@Composable
fun SidebarRow(label: @Composable () -> Unit, selected: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    if (calculatePaneScaffoldDirective(currentWindowAdaptiveInfo()).maxHorizontalPartitions == 1) {
        ListItem(
            headlineContent = label,
            trailingContent = { Icon(systemImage("chevron.right"), contentDescription = null) },
            modifier = modifier.clickable(onClick = onClick),
        )
    } else {
        NavigationDrawerItem(label = label, selected = selected, onClick = onClick, modifier = modifier)
    }
}
