// A split view's panes, kept in step with the data.
package dev.stack

import androidx.activity.compose.BackHandler
import androidx.compose.material3.adaptive.ExperimentalMaterial3AdaptiveApi
import androidx.compose.material3.adaptive.currentWindowAdaptiveInfo
import androidx.compose.material3.adaptive.layout.ListDetailPaneScaffoldRole
import androidx.compose.material3.adaptive.layout.PaneAdaptedValue
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldDestinationItem
import androidx.compose.material3.adaptive.layout.calculatePaneScaffoldDirective
import androidx.compose.material3.adaptive.navigation.ThreePaneScaffoldNavigator
import androidx.compose.material3.adaptive.navigation.rememberListDetailPaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect

/**
 * A ListDetailPaneScaffold's navigator whose panes are those the data says: with router/sidebarVisibility
 * detailOnly, one at a time; and the one shown when there's room for one, as on a phone, router/compactColumn's,
 * the page (detail) or the list (sidebar). The system's back, from the page, shows the list (Core.showSidebar).
 */
@OptIn(ExperimentalMaterial3AdaptiveApi::class)
@Composable
fun rememberSplitViewNavigator(): ThreePaneScaffoldNavigator<Nothing> {
    val core = LocalCore.current
    val directive = calculatePaneScaffoldDirective(currentWindowAdaptiveInfo()).let {
        if (core.model.columns == "detailOnly") it.copy(maxHorizontalPartitions = 1) else it
    }
    val shown = if (core.model.compact == "sidebar") ListDetailPaneScaffoldRole.List else ListDetailPaneScaffoldRole.Detail
    val navigator = rememberListDetailPaneScaffoldNavigator<Nothing>(
        scaffoldDirective = directive,
        initialDestinationHistory = listOf(ThreePaneScaffoldDestinationItem(shown)),
    )
    LaunchedEffect(shown) {
        if (navigator.currentDestination?.pane != shown) navigator.navigateTo(shown)
    }
    BackHandler(enabled = navigator.scaffoldValue[ListDetailPaneScaffoldRole.List] == PaneAdaptedValue.Hidden) {
        core.showSidebar()
    }
    return navigator
}
