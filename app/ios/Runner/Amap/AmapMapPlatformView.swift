import CoreLocation
import Flutter
import UIKit

#if canImport(MAMapKit)
import AMapFoundationKit
import MAMapKit

private final class TasteShopAnnotation: MAPointAnnotation {
  let shopId: String
  let shopName: String
  let status: String

  init(shopId: String, shopName: String, status: String, coordinate: CLLocationCoordinate2D) {
    self.shopId = shopId
    self.shopName = shopName
    self.status = status
    super.init()
    self.coordinate = coordinate
    self.title = shopName
  }
}

final class AmapMapPlatformView: NSObject, FlutterPlatformView, MAMapViewDelegate {
  private let mapView: MAMapView
  private let channel: FlutterMethodChannel
  private let imageFactory = AmapMarkerImageFactory()
  private var annotationsById: [String: TasteShopAnnotation] = [:]
  private var selectedId: String?
  private var isDark: Bool = false

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    binaryMessenger messenger: FlutterBinaryMessenger
  ) {
    let params = args as? [String: Any]
    let apiKey = (params?["apiKey"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    MAMapView.updatePrivacyShow(.didShow, privacyInfo: .didContain)
    MAMapView.updatePrivacyAgree(.didAgree)
    if !apiKey.isEmpty {
      AMapServices.shared().apiKey = apiKey
    }

    self.isDark = (params?["isDark"] as? Bool) ?? false
    self.mapView = MAMapView(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "com.tastetrail.app/amap_map_\(viewId)",
      binaryMessenger: messenger
    )

    super.init()

    mapView.delegate = self
    mapView.isRotateEnabled = false
    mapView.isRotateCameraEnabled = false
    mapView.showsCompass = false
    mapView.showsScale = true
    mapView.mapType = isDark ? .standardNight : .standard

    let showMyLocation = (params?["showMyLocation"] as? Bool) ?? true
    applyMyLocation(showMyLocation)

    if let lat = (params?["initialLat"] as? NSNumber)?.doubleValue,
       let lng = (params?["initialLng"] as? NSNumber)?.doubleValue {
      let zoom = (params?["initialZoom"] as? NSNumber)?.doubleValue ?? 14.0
      mapView.setCenter(CLLocationCoordinate2D(latitude: lat, longitude: lng), animated: false)
      mapView.setZoomLevel(zoom, animated: false)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleMethodCall(call, result: result)
    }

    DispatchQueue.main.async { [weak self] in
      self?.channel.invokeMethod("onMapReady", arguments: nil)
    }
  }

  func view() -> UIView {
    return mapView
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "setMarkers":
      let rawMarkers = (args?["markers"] as? [[String: Any]]) ?? []
      let nextSelected = args?["selectedId"] as? String
      syncMarkers(rawMarkers, nextSelectedId: nextSelected)
      result(nil)

    case "selectMarker":
      let nextSelected = args?["id"] as? String
      updateSelectedMarker(nextSelected)
      result(nil)

    case "moveCamera":
      if let lat = (args?["lat"] as? NSNumber)?.doubleValue,
         let lng = (args?["lng"] as? NSNumber)?.doubleValue {
        let zoom = (args?["zoom"] as? NSNumber)?.doubleValue
        let animated = (args?["animated"] as? Bool) ?? true
        mapView.setCenter(CLLocationCoordinate2D(latitude: lat, longitude: lng), animated: animated)
        if let zoom = zoom {
          mapView.setZoomLevel(zoom, animated: animated)
        }
      }
      result(nil)

    case "fitBounds":
      let points = (args?["points"] as? [[String: Any]]) ?? []
      let padding = CGFloat((args?["padding"] as? NSNumber)?.doubleValue ?? 64.0)
      let animated = (args?["animated"] as? Bool) ?? true
      fitBounds(points: points, padding: padding, animated: animated)
      result(nil)

    case "setDarkMode":
      let dark = (args?["isDark"] as? Bool) ?? false
      if dark != isDark {
        isDark = dark
        mapView.mapType = isDark ? .standardNight : .standard
        redrawAllAnnotations()
      }
      result(nil)

    case "setShowMyLocation":
      let enabled = (args?["enabled"] as? Bool) ?? true
      applyMyLocation(enabled)
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func applyMyLocation(_ enabled: Bool) {
    mapView.showsUserLocation = enabled
    mapView.userTrackingMode = .none
    if enabled {
      let rep = MAUserLocationRepresentation()
      rep.showsAccuracyRing = true
      rep.fillColor = UIColor(red: 0xD9 / 255.0, green: 0x6B / 255.0, blue: 0x27 / 255.0, alpha: 0.14)
      rep.strokeColor = UIColor(red: 0xD9 / 255.0, green: 0x6B / 255.0, blue: 0x27 / 255.0, alpha: 0.55)
      rep.lineWidth = 1.5
      mapView.update(rep)
    }
  }

  private func syncMarkers(_ rawMarkers: [[String: Any]], nextSelectedId: String?) {
    let existing = Array(annotationsById.values)
    if !existing.isEmpty {
      mapView.removeAnnotations(existing)
    }
    annotationsById.removeAll()
    selectedId = nextSelectedId

    var created: [TasteShopAnnotation] = []
    for raw in rawMarkers {
      guard let id = raw["id"] as? String,
            let lat = (raw["lat"] as? NSNumber)?.doubleValue,
            let lng = (raw["lng"] as? NSNumber)?.doubleValue else { continue }
      let name = (raw["name"] as? String) ?? ""
      let status = (raw["status"] as? String) ?? "mustRevisit"
      let annotation = TasteShopAnnotation(
        shopId: id,
        shopName: name,
        status: status,
        coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng)
      )
      annotationsById[id] = annotation
      created.append(annotation)
    }
    if !created.isEmpty {
      mapView.addAnnotations(created)
    }
  }

  private func updateSelectedMarker(_ nextSelectedId: String?) {
    let prevId = selectedId
    if prevId == nextSelectedId { return }
    selectedId = nextSelectedId

    if let prevId = prevId, let prev = annotationsById[prevId] {
      refreshAnnotationView(prev)
    }
    if let nextId = nextSelectedId, let next = annotationsById[nextId] {
      refreshAnnotationView(next)
    }
  }

  private func redrawAllAnnotations() {
    for annotation in annotationsById.values {
      refreshAnnotationView(annotation)
    }
  }

  private func refreshAnnotationView(_ annotation: TasteShopAnnotation) {
    guard let view = mapView.view(for: annotation) else { return }
    let isSelected = annotation.shopId == selectedId
    let img = imageFactory.imageFor(
      status: annotation.status,
      name: annotation.shopName,
      selected: isSelected,
      isDark: isDark
    )
    view.image = img
    view.centerOffset = CGPoint(x: 0, y: -img.size.height / 2.0)
    view.zIndex = isSelected ? 10 : 1
  }

  private func fitBounds(points: [[String: Any]], padding: CGFloat, animated: Bool) {
    let coords: [CLLocationCoordinate2D] = points.compactMap { pt in
      guard let lat = (pt["lat"] as? NSNumber)?.doubleValue,
            let lng = (pt["lng"] as? NSNumber)?.doubleValue else { return nil }
      return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
    guard !coords.isEmpty else { return }
    if coords.count == 1 {
      mapView.setCenter(coords[0], animated: animated)
      mapView.setZoomLevel(15.5, animated: animated)
      return
    }
    var minLat = coords[0].latitude
    var maxLat = coords[0].latitude
    var minLng = coords[0].longitude
    var maxLng = coords[0].longitude
    for coord in coords {
      minLat = min(minLat, coord.latitude)
      maxLat = max(maxLat, coord.latitude)
      minLng = min(minLng, coord.longitude)
      maxLng = max(maxLng, coord.longitude)
    }
    let center = CLLocationCoordinate2D(
      latitude: (minLat + maxLat) / 2.0,
      longitude: (minLng + maxLng) / 2.0
    )
    let span = MACoordinateSpan(
      latitudeDelta: max((maxLat - minLat) * 1.35, 0.004),
      longitudeDelta: max((maxLng - minLng) * 1.35, 0.004)
    )
    let region = MACoordinateRegion(center: center, span: span)
    mapView.setRegion(region, animated: animated)
  }

  // MARK: - MAMapViewDelegate

  func mapView(_ mapView: MAMapView!, viewFor annotation: MAAnnotation!) -> MAAnnotationView! {
    guard let shopAnnotation = annotation as? TasteShopAnnotation else {
      return nil
    }
    let reuseId = "TasteShopPin"
    let view = mapView.dequeueReusableAnnotationView(withIdentifier: reuseId)
      ?? MAAnnotationView(annotation: shopAnnotation, reuseIdentifier: reuseId)!
    view.annotation = shopAnnotation
    view.canShowCallout = false
    let isSelected = shopAnnotation.shopId == selectedId
    let img = imageFactory.imageFor(
      status: shopAnnotation.status,
      name: shopAnnotation.shopName,
      selected: isSelected,
      isDark: isDark
    )
    view.image = img
    view.centerOffset = CGPoint(x: 0, y: -img.size.height / 2.0)
    view.zIndex = isSelected ? 10 : 1
    return view
  }

  func mapView(_ mapView: MAMapView!, didSelect view: MAAnnotationView!) {
    guard let shopAnnotation = view.annotation as? TasteShopAnnotation else { return }
    mapView.deselectAnnotation(shopAnnotation, animated: false)
    channel.invokeMethod("onMarkerTap", arguments: ["id": shopAnnotation.shopId])
  }

  func mapView(_ mapView: MAMapView!, didSingleTappedAt coordinate: CLLocationCoordinate2D) {
    channel.invokeMethod("onMapTap", arguments: nil)
  }
}
#else
/// Fallback PlatformView before `pod install` installs `AMap3DMap-NO-IDFA`.
final class AmapMapPlatformView: NSObject, FlutterPlatformView {
  private let containerView: UIView

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    binaryMessenger messenger: FlutterBinaryMessenger
  ) {
    self.containerView = UIView(frame: frame)
    super.init()
  }

  func view() -> UIView {
    return containerView
  }
}
#endif
