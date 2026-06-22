package com.sonhoang.pauz.glance

import android.content.Context
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.color.ColorProvider
import androidx.glance.background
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
 *
 * The widget paints its own day/night surface and uses explicit, contrasting
 * text colors so it stays legible on any wallpaper — without a background and
 * explicit colors, the default dark text renders invisibly on dark home screens.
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

    val surface = GlanceModifier.fillMaxSize().background(Surface).cornerRadius(16.dp).padding(16.dp)

    if (task == null) {
      Column(
          modifier = surface,
          verticalAlignment = Alignment.Vertical.CenterVertically,
          horizontalAlignment = Alignment.Horizontal.Start,
      ) {
        Text(
            "Pauz",
            style =
                TextStyle(fontSize = 18.sp, fontWeight = FontWeight.Bold, color = OnSurface),
        )
        Text("No active context", style = TextStyle(fontSize = 13.sp, color = Muted))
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
        modifier = surface.then(tap),
        verticalAlignment = Alignment.Vertical.Top,
        horizontalAlignment = Alignment.Horizontal.Start,
    ) {
      Text("NOW", style = TextStyle(fontSize = 11.sp, fontWeight = FontWeight.Medium, color = Accent))
      Text(
          task,
          style = TextStyle(fontSize = 16.sp, fontWeight = FontWeight.Bold, color = OnSurface),
          maxLines = 2,
      )
      if (nextStep != null) {
        Text(nextStep, style = TextStyle(fontSize = 13.sp, color = Muted), maxLines = 3)
      }
    }
  }

  companion object {
    /** Widget surface: light card by day, dark purple-tinted card by night. */
    private val Surface = ColorProvider(day = Color(0xFFFFFFFF), night = Color(0xFF1B1830))
    /** Primary text (task / app name) — high contrast on the surface. */
    private val OnSurface = ColorProvider(day = Color(0xFF1A1A1A), night = Color(0xFFF2F2F7))
    /** Secondary text (next step / placeholder hint). */
    private val Muted = ColorProvider(day = Color(0xFF6B6B6B), night = Color(0xFFB8B5C8))
    /** Brand accent (#534AB7) for the "NOW" label, lightened for dark mode. */
    private val Accent = ColorProvider(day = Color(0xFF534AB7), night = Color(0xFF9D94FF))
  }
}
