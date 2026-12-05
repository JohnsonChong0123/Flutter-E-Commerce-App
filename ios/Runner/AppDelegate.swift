import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let apiKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
      !apiKey.isEmpty,
      apiKey != "your_ios_google_maps_api_key"
    {
      GMSServices.provideAPIKey(apiKey)
    } else {
      NSLog("Google Maps iOS API key is missing. Configure GOOGLE_MAPS_API_KEY in FlutterConfig.xcconfig.")
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard
      let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AddressPickerGoogleMaps")
    else {
      NSLog("Unable to register the iOS Google Maps platform view.")
      return
    }

    let mapRegistry = AddressPickerMapRegistry()
    let messenger = registrar.messenger()
    let flutterApi = GoogleMapFlutterApi(binaryMessenger: messenger)
    registrar.register(
      AddressPickerMapViewFactory(mapRegistry: mapRegistry, flutterApi: flutterApi),
      withId: AddressPickerMapViewFactory.viewType
    )
    GoogleMapHostApiSetup.setUp(
      binaryMessenger: messenger,
      api: AddressPickerGoogleMapHostApi(mapRegistry: mapRegistry)
    )
  }
}
