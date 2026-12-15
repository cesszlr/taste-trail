package com.tastetrail.taste_trail.amap

import android.app.Activity
import android.app.Application
import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.view.View
import com.amap.api.maps.AMap
import com.amap.api.maps.CameraUpdateFactory
import com.amap.api.maps.MapsInitializer
import com.amap.api.maps.TextureMapView
import com.amap.api.maps.model.LatLng
import com.amap.api.maps.model.LatLngBounds
import com.amap.api.maps.model.Marker
import com.amap.api.maps.model.MarkerOptions
import com.amap.api.maps.model.MyLocationStyle
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView

private data class MarkerRecord(
    val id: String,
    val name: String,
    val status: String,
    val marker: Marker,
)

class AmapMapPlatformView(
    private val context: Context,
    private val activity: Activity?,
    messenger: BinaryMessenger,
    viewId: Int,
    creationParams: Map<String, Any?>?,
) : PlatformView, MethodChannel.MethodCallHandler, Application.ActivityLifecycleCallbacks {

    private val channel = MethodChannel(messenger, "com.tastetrail.app/amap_map_$viewId")
    private val bitmapFactory = AmapMarkerBitmapFactory(context)
    private val mapView: TextureMapView
    private val aMap: AMap
    private val markersById = LinkedHashMap<String, MarkerRecord>()
    private var selectedId: String? = null
    private var isDark: Boolean = (creationParams?.get("isDark") as? Boolean) ?: false
    private var disposed = false

    init {
        val apiKey = (creationParams?.get("apiKey") as? String)?.trim().orEmpty()
        MapsInitializer.updatePrivacyShow(context, true, true)
        MapsInitializer.updatePrivacyAgree(context, true)
        if (apiKey.isNotEmpty()) {
            MapsInitializer.setApiKey(apiKey)
        }

        mapView = TextureMapView(context)
        mapView.onCreate(null)
        mapView.onResume()

        aMap = mapView.map
        aMap.uiSettings.apply {
            isZoomControlsEnabled = false
            isMyLocationButtonEnabled = false
            isScaleControlsEnabled = true
            isCompassEnabled = false
            isRotateGesturesEnabled = false
            isTiltGesturesEnabled = false
        }

        applyDarkMode(isDark)
        val showMyLocation = (creationParams?.get("showMyLocation") as? Boolean) ?: true
        applyMyLocation(showMyLocation)

        val initialLat = (creationParams?.get("initialLat") as? Number)?.toDouble()
        val initialLng = (creationParams?.get("initialLng") as? Number)?.toDouble()
        val initialZoom = (creationParams?.get("initialZoom") as? Number)?.toFloat() ?: 14f
        if (initialLat != null && initialLng != null) {
            aMap.moveCamera(
                CameraUpdateFactory.newLatLngZoom(LatLng(initialLat, initialLng), initialZoom)
            )
        }

        aMap.setOnMarkerClickListener { marker ->
            val shopId = marker.`object` as? String
            if (shopId != null) {
                channel.invokeMethod("onMarkerTap", mapOf("id" to shopId))
                true
            } else {
                false
            }
        }

        aMap.setOnMapClickListener {
            channel.invokeMethod("onMapTap", null)
        }

        aMap.setOnMapLoadedListener {
            if (!disposed) {
                channel.invokeMethod("onMapReady", null)
            }
        }

        channel.setMethodCallHandler(this)
        activity?.application?.registerActivityLifecycleCallbacks(this)
    }

    override fun getView(): View = mapView

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (disposed) {
            result.success(null)
            return
        }
        when (call.method) {
            "setMarkers" -> {
                @Suppress("UNCHECKED_CAST")
                val rawMarkers = call.argument<List<Map<String, Any?>>>("markers").orEmpty()
                val nextSelectedId = call.argument<String>("selectedId")
                syncMarkers(rawMarkers, nextSelectedId)
                result.success(null)
            }

            "selectMarker" -> {
                val nextSelectedId = call.argument<String>("id")
                updateSelectedMarker(nextSelectedId)
                result.success(null)
            }

            "moveCamera" -> {
                val lat = call.argument<Number>("lat")?.toDouble()
                val lng = call.argument<Number>("lng")?.toDouble()
                val zoom = call.argument<Number>("zoom")?.toFloat()
                val animated = call.argument<Boolean>("animated") ?: true
                if (lat != null && lng != null) {
                    val target = LatLng(lat, lng)
                    val update = if (zoom != null) {
                        CameraUpdateFactory.newLatLngZoom(target, zoom)
                    } else {
                        CameraUpdateFactory.newLatLng(target)
                    }
                    if (animated) {
                        aMap.animateCamera(update)
                    } else {
                        aMap.moveCamera(update)
                    }
                }
                result.success(null)
            }

            "fitBounds" -> {
                @Suppress("UNCHECKED_CAST")
                val points = call.argument<List<Map<String, Any?>>>("points").orEmpty()
                val paddingDp = call.argument<Number>("padding")?.toFloat() ?: 64f
                val animated = call.argument<Boolean>("animated") ?: true
                fitBounds(points, paddingDp, animated)
                result.success(null)
            }

            "setDarkMode" -> {
                val dark = call.argument<Boolean>("isDark") ?: false
                if (dark != isDark) {
                    isDark = dark
                    applyDarkMode(isDark)
                    redrawAllMarkerIcons()
                }
                result.success(null)
            }

            "setShowMyLocation" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                applyMyLocation(enabled)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun applyDarkMode(dark: Boolean) {
        aMap.mapType = if (dark) AMap.MAP_TYPE_NIGHT else AMap.MAP_TYPE_NORMAL
    }

    private fun applyMyLocation(enabled: Boolean) {
        if (enabled) {
            val style = MyLocationStyle().apply {
                myLocationType(MyLocationStyle.LOCATION_TYPE_SHOW)
                showMyLocation(true)
                strokeColor(Color.argb(140, 217, 107, 39))
                radiusFillColor(Color.argb(36, 217, 107, 39))
                strokeWidth(2f)
            }
            aMap.myLocationStyle = style
        }
        aMap.isMyLocationEnabled = enabled
    }

    private fun syncMarkers(
        rawMarkers: List<Map<String, Any?>>,
        nextSelectedId: String?,
    ) {
        for (record in markersById.values) {
            record.marker.remove()
        }
        markersById.clear()
        selectedId = nextSelectedId

        for (raw in rawMarkers) {
            val id = raw["id"] as? String ?: continue
            val name = raw["name"] as? String ?: ""
            val status = raw["status"] as? String ?: "mustRevisit"
            val lat = (raw["lat"] as? Number)?.toDouble() ?: continue
            val lng = (raw["lng"] as? Number)?.toDouble() ?: continue
            val isSelected = id == selectedId

            val options = MarkerOptions()
                .position(LatLng(lat, lng))
                .anchor(0.5f, 1.0f)
                .zIndex(if (isSelected) 10f else 1f)
                .icon(
                    bitmapFactory.descriptorFor(
                        status = status,
                        name = name,
                        selected = isSelected,
                        isDark = isDark,
                    )
                )

            val marker = aMap.addMarker(options)
            if (marker != null) {
                marker.`object` = id
                markersById[id] = MarkerRecord(
                    id = id,
                    name = name,
                    status = status,
                    marker = marker,
                )
            }
        }
    }

    private fun updateSelectedMarker(nextSelectedId: String?) {
        val prevId = selectedId
        if (prevId == nextSelectedId) return
        selectedId = nextSelectedId

        prevId?.let { id ->
            markersById[id]?.let { record ->
                record.marker.zIndex = 1f
                record.marker.setIcon(
                    bitmapFactory.descriptorFor(
                        status = record.status,
                        name = record.name,
                        selected = false,
                        isDark = isDark,
                    )
                )
            }
        }

        nextSelectedId?.let { id ->
            markersById[id]?.let { record ->
                record.marker.zIndex = 10f
                record.marker.setIcon(
                    bitmapFactory.descriptorFor(
                        status = record.status,
                        name = record.name,
                        selected = true,
                        isDark = isDark,
                    )
                )
            }
        }
    }

    private fun redrawAllMarkerIcons() {
        for (record in markersById.values) {
            val isSelected = record.id == selectedId
            record.marker.setIcon(
                bitmapFactory.descriptorFor(
                    status = record.status,
                    name = record.name,
                    selected = isSelected,
                    isDark = isDark,
                )
            )
        }
    }

    private fun fitBounds(
        points: List<Map<String, Any?>>,
        paddingDp: Float,
        animated: Boolean,
    ) {
        val coords = points.mapNotNull { pt ->
            val lat = (pt["lat"] as? Number)?.toDouble()
            val lng = (pt["lng"] as? Number)?.toDouble()
            if (lat != null && lng != null) LatLng(lat, lng) else null
        }
        if (coords.isEmpty()) return
        if (coords.size == 1) {
            val update = CameraUpdateFactory.newLatLngZoom(coords.first(), 15.5f)
            if (animated) aMap.animateCamera(update) else aMap.moveCamera(update)
            return
        }
        val builder = LatLngBounds.Builder()
        for (pt in coords) {
            builder.include(pt)
        }
        val paddingPx = (paddingDp * context.resources.displayMetrics.density).toInt()
        val update = CameraUpdateFactory.newLatLngBounds(builder.build(), paddingPx)
        if (animated) aMap.animateCamera(update) else aMap.moveCamera(update)
    }

    override fun dispose() {
        if (disposed) return
        disposed = true
        channel.setMethodCallHandler(null)
        activity?.application?.unregisterActivityLifecycleCallbacks(this)
        mapView.onPause()
        mapView.onDestroy()
    }

    override fun onActivityResumed(act: Activity) {
        if (!disposed && act == activity) mapView.onResume()
    }

    override fun onActivityPaused(act: Activity) {
        if (!disposed && act == activity) mapView.onPause()
    }

    override fun onActivityDestroyed(act: Activity) {
        if (!disposed && act == activity) dispose()
    }

    override fun onActivityCreated(act: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityStarted(act: Activity) = Unit
    override fun onActivityStopped(act: Activity) = Unit
    override fun onActivitySaveInstanceState(act: Activity, outState: Bundle) = Unit
}
