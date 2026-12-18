package com.tastetrail.taste_trail.amap

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.util.LruCache
import com.amap.api.maps.model.BitmapDescriptor
import com.amap.api.maps.model.BitmapDescriptorFactory
import kotlin.math.ceil
import kotlin.math.max

/**
 * Renders TasteTrail-styled status markers (mustRevisit / casual / wishlist / triedOnce / avoided)
 * with optional selected-state enlargement and floating name pill.
 */
class AmapMarkerBitmapFactory(context: Context) {
    private val density = context.resources.displayMetrics.density
    private val cache = LruCache<String, BitmapDescriptor>(160)

    fun descriptorFor(
        status: String,
        name: String,
        selected: Boolean,
        isDark: Boolean,
    ): BitmapDescriptor {
        val label = if (selected) truncateLabel(name) else ""
        val key = "$status|$selected|$isDark|$label"
        cache.get(key)?.let { return it }

        val bitmap = renderBitmap(
            status = status,
            label = label,
            selected = selected,
            isDark = isDark,
        )
        val descriptor = BitmapDescriptorFactory.fromBitmap(bitmap)
        cache.put(key, descriptor)
        return descriptor
    }

    private fun truncateLabel(raw: String): String {
        val trimmed = raw.trim()
        return if (trimmed.length <= 8) trimmed else "${trimmed.substring(0, 7)}…"
    }

    private fun dp(value: Float): Float = value * density

    private fun renderBitmap(
        status: String,
        label: String,
        selected: Boolean,
        isDark: Boolean,
    ): Bitmap {
        val scale = if (selected) 1.24f else 1.0f
        val pinRadius = dp(12.5f * scale)
        val pinTail = dp(7.5f * scale)
        val shadowPad = dp(4f)

        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = dp(11.5f)
            typeface = Typeface.create(Typeface.SERIF, Typeface.BOLD)
            color = if (isDark) Color.parseColor("#F2EAE1") else Color.parseColor("#3D2314")
        }

        val hasLabel = selected && label.isNotEmpty()
        val labelHPadding = dp(9f)
        val labelHeight = if (hasLabel) dp(24f) else 0f
        val labelGap = if (hasLabel) dp(5f) else 0f
        val labelWidth = if (hasLabel) labelPaint.measureText(label) + labelHPadding * 2 else 0f

        val pinWidth = pinRadius * 2f + shadowPad * 2f
        val totalWidth = ceil(max(pinWidth, labelWidth + shadowPad * 2f)).toInt().coerceAtLeast(1)
        val totalHeight = ceil(
            shadowPad + labelHeight + labelGap + pinRadius * 2f + pinTail + shadowPad
        ).toInt().coerceAtLeast(1)

        val bitmap = Bitmap.createBitmap(totalWidth, totalHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val centerX = totalWidth / 2f

        // 1. Optional floating name pill above selected marker
        if (hasLabel) {
            val pillLeft = centerX - labelWidth / 2f
            val pillTop = shadowPad
            val pillRect = RectF(pillLeft, pillTop, pillLeft + labelWidth, pillTop + labelHeight)
            val corner = labelHeight / 2f

            val pillBgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.FILL
                color = if (isDark) Color.parseColor("#222226") else Color.parseColor("#FFFFFF")
                setShadowLayer(dp(3f), 0f, dp(1.5f), Color.argb(65, 0, 0, 0))
            }
            canvas.drawRoundRect(pillRect, corner, corner, pillBgPaint)

            val pillBorderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = dp(1.2f)
                color = accentColor(status, isDark)
            }
            canvas.drawRoundRect(pillRect, corner, corner, pillBorderPaint)

            val fm = labelPaint.fontMetrics
            val textBaseline = pillRect.centerY() - (fm.ascent + fm.descent) / 2f
            val textWidth = labelPaint.measureText(label)
            canvas.drawText(label, centerX - textWidth / 2f, textBaseline, labelPaint)
        }

        // 2. Pin body (teardrop circle + pointer tip)
        val pinCenterY = shadowPad + labelHeight + labelGap + pinRadius
        val tipY = pinCenterY + pinRadius + pinTail

        val pinPath = Path().apply {
            addCircle(centerX, pinCenterY, pinRadius, Path.Direction.CW)
            moveTo(centerX - pinRadius * 0.62f, pinCenterY + pinRadius * 0.65f)
            lineTo(centerX, tipY)
            lineTo(centerX + pinRadius * 0.62f, pinCenterY + pinRadius * 0.65f)
            close()
        }

        val accent = accentColor(status, isDark)
        val isWishlist = status == "wishlist"

        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = if (isWishlist) {
                if (isDark) Color.parseColor("#222226") else Color.parseColor("#FAF5EE")
            } else {
                accent
            }
            setShadowLayer(dp(3f), 0f, dp(1.5f), Color.argb(75, 0, 0, 0))
        }
        canvas.drawPath(pinPath, fillPaint)

        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = dp(if (selected) 2.2f else 1.8f)
            color = if (isWishlist) accent else Color.WHITE
            if (isWishlist) {
                pathEffect = DashPathEffect(floatArrayOf(dp(3.5f), dp(2.2f)), 0f)
            }
        }
        canvas.drawCircle(centerX, pinCenterY, pinRadius - dp(0.8f), borderPaint)

        // 3. Inner stamp dot / glyph
        val innerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = if (isWishlist) accent else Color.WHITE
        }
        canvas.drawCircle(centerX, pinCenterY, pinRadius * 0.34f, innerPaint)

        return bitmap
    }

    private fun accentColor(status: String, isDark: Boolean): Int {
        return when (status) {
            "mustRevisit" -> if (isDark) Color.parseColor("#E5B869") else Color.parseColor("#D96B27")
            "casual" -> if (isDark) Color.parseColor("#C69749") else Color.parseColor("#7A4424")
            "wishlist" -> if (isDark) Color.parseColor("#E5B869") else Color.parseColor("#D96B27")
            "triedOnce" -> if (isDark) Color.parseColor("#A39A91") else Color.parseColor("#7A5C48")
            "avoided" -> if (isDark) Color.parseColor("#948D85") else Color.parseColor("#856F5E")
            else -> if (isDark) Color.parseColor("#E5B869") else Color.parseColor("#D96B27")
        }
    }
}
