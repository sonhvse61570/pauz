package com.sonhoang.pauz.glance

import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver

/**
 * App-widget receiver bound to [PauzGlanceWidget]. The class name `PauzWidgetReceiver`
 * must match the `androidName` passed from `HomeWidgetGateway.setData` on the Flutter side.
 */
class PauzWidgetReceiver : HomeWidgetGlanceWidgetReceiver<PauzGlanceWidget>() {
  override val glanceAppWidget = PauzGlanceWidget()
}
