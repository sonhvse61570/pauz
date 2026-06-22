package com.sonhoang.pauz.glance

import android.content.Context
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.provideContent
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.padding
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import com.sonhoang.pauz.MainActivity
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.actionStartActivity

/**
 * Home-screen Glance widget showing the most recent active snapshot. Reads the
 * `task` / `nextStep` / `snapshotId` keys that the Flutter side writes through
 * `home_widget`. Tapping deep-links into the snapshot's resume screen.
 */
class PauzGlanceWidget : GlanceAppWidget() {

  override val stateDefinition = HomeWidgetGlanceStateDefinition()

  override suspend fun provideGlance(context: Context, id: GlanceId) {
    provideContent { Content(context, currentState()) }
  }

  @Composable
  private fun Content(context: Context, state: HomeWidgetGlanceState) {
    val prefs = state.preferences
    val task = prefs.getString("task", null)?.takeIf { it.isNotEmpty() }
    val nextStep = prefs.getString("nextStep", null)?.takeIf { it.isNotEmpty() }
    val snapshotId = prefs.getString("snapshotId", null)?.takeIf { it.isNotEmpty() }

    if (task == null) {
      Column(
          modifier = GlanceModifier.fillMaxSize().padding(16.dp),
          verticalAlignment = Alignment.Vertical.CenterVertically,
          horizontalAlignment = Alignment.Horizontal.Start,
      ) {
        Text("Pauz", style = TextStyle(fontSize = 18.sp, fontWeight = FontWeight.Bold))
        Text("No active context", style = TextStyle(fontSize = 13.sp))
      }
      return
    }

    val tap =
        if (snapshotId != null) {
          GlanceModifier.clickable(
              onClick =
                  actionStartActivity<MainActivity>(
                      context,
                      Uri.parse("pauz://snapshot/$snapshotId"),
                  ))
        } else {
          GlanceModifier
        }

    Column(
        modifier = GlanceModifier.fillMaxSize().padding(16.dp).then(tap),
        verticalAlignment = Alignment.Vertical.Top,
        horizontalAlignment = Alignment.Horizontal.Start,
    ) {
      Text("NOW", style = TextStyle(fontSize = 11.sp))
      Text(task, style = TextStyle(fontSize = 16.sp, fontWeight = FontWeight.Bold), maxLines = 2)
      if (nextStep != null) {
        Text(nextStep, style = TextStyle(fontSize = 13.sp), maxLines = 3)
      }
    }
  }
}
