import Flutter
import GoogleMaps
import UIKit

final class AddressPickerMapRegistry {
  private var maps: [Int64: GMSMapView] = [:]
  private var pendingCameraUpdates: [Int64: [GMSCameraUpdate]] = [:]

  func attachMap(_ map: GMSMapView, viewId: Int64) {
    maps[viewId] = map
    if let updates = pendingCameraUpdates.removeValue(forKey: viewId) {
      updates.forEach { map.animate(with: $0) }
    }
  }

  func detachMap(viewId: Int64) {
    maps.removeValue(forKey: viewId)
    pendingCameraUpdates.removeValue(forKey: viewId)
  }

  func moveCamera(viewId: Int64, update: GMSCameraUpdate) {
    guard let map = maps[viewId] else {
      pendingCameraUpdates[viewId, default: []].append(update)
      return
    }
    map.animate(with: update)
  }
}

final class AddressPickerGoogleMapHostApi: GoogleMapHostApi {
  private let mapRegistry: AddressPickerMapRegistry

  init(mapRegistry: AddressPickerMapRegistry) {
    self.mapRegistry = mapRegistry
  }

  func initializeMap(viewId: Int64) throws {}

  func moveCamera(viewId: Int64, latitude: Double, longitude: Double, zoom: Double) throws {
    let camera = GMSCameraPosition.camera(
      withLatitude: latitude,
      longitude: longitude,
      zoom: Float(zoom)
    )
    mapRegistry.moveCamera(viewId: viewId, update: GMSCameraUpdate.setCamera(camera))
  }
}

final class AddressPickerMapViewFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "com.example.e_commerce_client/address_picker_map_view"

  private let mapRegistry: AddressPickerMapRegistry
  private let flutterApi: GoogleMapFlutterApi

  init(mapRegistry: AddressPickerMapRegistry, flutterApi: GoogleMapFlutterApi) {
    self.mapRegistry = mapRegistry
    self.flutterApi = flutterApi
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    AddressPickerMapView(
      frame: frame,
      viewId: viewId,
      mapRegistry: mapRegistry,
      flutterApi: flutterApi
    )
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

final class AddressPickerMapView: NSObject, FlutterPlatformView, GMSMapViewDelegate {
  private let mapView: GMSMapView
  private let viewId: Int64
  private let mapRegistry: AddressPickerMapRegistry
  private let flutterApi: GoogleMapFlutterApi

  init(
    frame: CGRect,
    viewId: Int64,
    mapRegistry: AddressPickerMapRegistry,
    flutterApi: GoogleMapFlutterApi
  ) {
    self.viewId = viewId
    self.mapRegistry = mapRegistry
    self.flutterApi = flutterApi
    mapView = GMSMapView(frame: frame)
    super.init()

    mapView.settings.compassButton = true
    mapView.settings.zoomGestures = true
    mapView.delegate = self
    mapRegistry.attachMap(mapView, viewId: viewId)
  }

  func view() -> UIView {
    mapView
  }

  func mapView(_ mapView: GMSMapView, idleAt position: GMSCameraPosition) {
    flutterApi.onCameraIdle(
      viewId: viewId,
      latitude: position.target.latitude,
      longitude: position.target.longitude
    ) { _ in }
  }

  func mapView(_ mapView: GMSMapView, didEndDragging marker: GMSMarker) {
    flutterApi.onMarkerDragEnd(
      viewId: viewId,
      latitude: marker.position.latitude,
      longitude: marker.position.longitude
    ) { _ in }
  }

  deinit {
    mapRegistry.detachMap(viewId: viewId)
  }
}
