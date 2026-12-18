import UIKit

/// Renders TasteTrail-styled status marker images with optional selected-state name pill.
final class AmapMarkerImageFactory {
  private let cache = NSCache<NSString, UIImage>()

  init() {
    cache.countLimit = 160
  }

  func imageFor(status: String, name: String, selected: Bool, isDark: Bool) -> UIImage {
    let label = selected ? truncateLabel(name) : ""
    let key = "\(status)|\(selected)|\(isDark)|\(label)" as NSString
    if let cached = cache.object(forKey: key) {
      return cached
    }
    let image = renderImage(status: status, label: label, selected: selected, isDark: isDark)
    cache.setObject(image, forKey: key)
    return image
  }

  private func truncateLabel(_ raw: String) -> String {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.count <= 8 {
      return trimmed
    }
    return String(trimmed.prefix(7)) + "…"
  }

  private func renderImage(status: String, label: String, selected: Bool, isDark: Bool) -> UIImage {
    let scale: CGFloat = selected ? 1.24 : 1.0
    let pinRadius: CGFloat = 12.5 * scale
    let pinTail: CGFloat = 7.5 * scale
    let shadowPad: CGFloat = 4.0

    let labelFont = UIFont.systemFont(ofSize: 11.5, weight: .semibold)
    let labelTextColor = isDark
      ? UIColor(red: 0xF2 / 255.0, green: 0xEA / 255.0, blue: 0xE1 / 255.0, alpha: 1.0)
      : UIColor(red: 0x3D / 255.0, green: 0x23 / 255.0, blue: 0x14 / 255.0, alpha: 1.0)
    let labelAttrs: [NSAttributedString.Key: Any] = [
      .font: labelFont,
      .foregroundColor: labelTextColor,
    ]

    let hasLabel = selected && !label.isEmpty
    let labelHPadding: CGFloat = 9.0
    let labelHeight: CGFloat = hasLabel ? 24.0 : 0.0
    let labelGap: CGFloat = hasLabel ? 5.0 : 0.0
    let labelSize = hasLabel ? (label as NSString).size(withAttributes: labelAttrs) : .zero
    let labelWidth = hasLabel ? ceil(labelSize.width) + labelHPadding * 2.0 : 0.0

    let pinWidth = pinRadius * 2.0 + shadowPad * 2.0
    let totalWidth = max(ceil(max(pinWidth, labelWidth + shadowPad * 2.0)), 1.0)
    let totalHeight = max(
      ceil(shadowPad + labelHeight + labelGap + pinRadius * 2.0 + pinTail + shadowPad),
      1.0
    )

    let format = UIGraphicsImageRendererFormat.default()
    format.opaque = false
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: totalWidth, height: totalHeight), format: format)

    return renderer.image { ctx in
      let cg = ctx.cgContext
      let centerX = totalWidth / 2.0
      let accent = accentColor(status: status, isDark: isDark)

      // 1. Optional floating name pill above selected marker
      if hasLabel {
        let pillRect = CGRect(
          x: centerX - labelWidth / 2.0,
          y: shadowPad,
          width: labelWidth,
          height: labelHeight
        )
        let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: labelHeight / 2.0)

        cg.saveGState()
        cg.setShadow(
          offset: CGSize(width: 0, height: 1.5),
          blur: 3.0,
          color: UIColor.black.withAlphaComponent(0.25).cgColor
        )
        let pillFill = isDark
          ? UIColor(red: 0x22 / 255.0, green: 0x22 / 255.0, blue: 0x26 / 255.0, alpha: 1.0)
          : UIColor.white
        pillFill.setFill()
        pillPath.fill()
        cg.restoreGState()

        accent.setStroke()
        pillPath.lineWidth = 1.2
        pillPath.stroke()

        let textRect = CGRect(
          x: centerX - labelSize.width / 2.0,
          y: pillRect.midY - labelSize.height / 2.0,
          width: labelSize.width,
          height: labelSize.height
        )
        (label as NSString).draw(in: textRect, withAttributes: labelAttrs)
      }

      // 2. Pin teardrop path
      let pinCenterY = shadowPad + labelHeight + labelGap + pinRadius
      let tipY = pinCenterY + pinRadius + pinTail

      let pinPath = UIBezierPath()
      pinPath.addArc(
        withCenter: CGPoint(x: centerX, y: pinCenterY),
        radius: pinRadius,
        startAngle: 0,
        endAngle: CGFloat.pi * 2.0,
        clockwise: true
      )
      pinPath.move(to: CGPoint(x: centerX - pinRadius * 0.62, y: pinCenterY + pinRadius * 0.65))
      pinPath.addLine(to: CGPoint(x: centerX, y: tipY))
      pinPath.addLine(to: CGPoint(x: centerX + pinRadius * 0.62, y: pinCenterY + pinRadius * 0.65))
      pinPath.close()

      let isWishlist = status == "wishlist"
      let pinFill: UIColor = isWishlist
        ? (isDark
          ? UIColor(red: 0x22 / 255.0, green: 0x22 / 255.0, blue: 0x26 / 255.0, alpha: 1.0)
          : UIColor(red: 0xFA / 255.0, green: 0xF5 / 255.0, blue: 0xEE / 255.0, alpha: 1.0))
        : accent

      cg.saveGState()
      cg.setShadow(
        offset: CGSize(width: 0, height: 1.5),
        blur: 3.0,
        color: UIColor.black.withAlphaComponent(0.30).cgColor
      )
      pinFill.setFill()
      pinPath.fill()
      cg.restoreGState()

      let borderCircle = UIBezierPath(
        arcCenter: CGPoint(x: centerX, y: pinCenterY),
        radius: pinRadius - 0.8,
        startAngle: 0,
        endAngle: CGFloat.pi * 2.0,
        clockwise: true
      )
      borderCircle.lineWidth = selected ? 2.2 : 1.8
      if isWishlist {
        let pattern: [CGFloat] = [3.5, 2.2]
        borderCircle.setLineDash(pattern, count: pattern.count, phase: 0)
        accent.setStroke()
      } else {
        UIColor.white.setStroke()
      }
      borderCircle.stroke()

      // 3. Inner dot
      let innerRadius = pinRadius * 0.34
      let innerCircle = UIBezierPath(
        ovalIn: CGRect(
          x: centerX - innerRadius,
          y: pinCenterY - innerRadius,
          width: innerRadius * 2.0,
          height: innerRadius * 2.0
        )
      )
      (isWishlist ? accent : UIColor.white).setFill()
      innerCircle.fill()
    }
  }

  private func accentColor(status: String, isDark: Bool) -> UIColor {
    switch status {
    case "mustRevisit":
      return isDark
        ? UIColor(red: 0xE5 / 255.0, green: 0xB8 / 255.0, blue: 0x69 / 255.0, alpha: 1.0)
        : UIColor(red: 0xD9 / 255.0, green: 0x6B / 255.0, blue: 0x27 / 255.0, alpha: 1.0)
    case "casual":
      return isDark
        ? UIColor(red: 0xC6 / 255.0, green: 0x97 / 255.0, blue: 0x49 / 255.0, alpha: 1.0)
        : UIColor(red: 0x7A / 255.0, green: 0x44 / 255.0, blue: 0x24 / 255.0, alpha: 1.0)
    case "wishlist":
      return isDark
        ? UIColor(red: 0xE5 / 255.0, green: 0xB8 / 255.0, blue: 0x69 / 255.0, alpha: 1.0)
        : UIColor(red: 0xD9 / 255.0, green: 0x6B / 255.0, blue: 0x27 / 255.0, alpha: 1.0)
    case "triedOnce":
      return isDark
        ? UIColor(red: 0xA3 / 255.0, green: 0x9A / 255.0, blue: 0x91 / 255.0, alpha: 1.0)
        : UIColor(red: 0x7A / 255.0, green: 0x5C / 255.0, blue: 0x48 / 255.0, alpha: 1.0)
    case "avoided":
      return isDark
        ? UIColor(red: 0x94 / 255.0, green: 0x8D / 255.0, blue: 0x85 / 255.0, alpha: 1.0)
        : UIColor(red: 0x85 / 255.0, green: 0x6F / 255.0, blue: 0x5E / 255.0, alpha: 1.0)
    default:
      return isDark
        ? UIColor(red: 0xE5 / 255.0, green: 0xB8 / 255.0, blue: 0x69 / 255.0, alpha: 1.0)
        : UIColor(red: 0xD9 / 255.0, green: 0x6B / 255.0, blue: 0x27 / 255.0, alpha: 1.0)
    }
  }
}
