import Flutter
import UIKit
import QuartzCore
import Metal

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
#if SPAN_CAPTURE_RENDERER
  private var rendererEvidenceChannel: FlutterMethodChannel?
#endif

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
#if SPAN_CAPTURE_RENDERER
    // Example-only native simulator evidence. Public UIKit/QuartzCore/Metal
    // APIs; this does not mutate the renderer or set a claimed backend.
    let channel = FlutterMethodChannel(name: "span.capture.renderer",
                                       binaryMessenger: engineBridge.applicationRegistrar.messenger())
    rendererEvidenceChannel = channel
    NSLog("Span native renderer evidence channel registered on implicit engine")
    channel.setMethodCallHandler { call, result in
      guard call.method == "renderer" else { result(FlutterMethodNotImplemented); return }
      func findFlutter(_ controller: UIViewController?) -> FlutterViewController? {
        guard let controller = controller else { return nil }
        if let flutterController = controller as? FlutterViewController { return flutterController }
        if let presented = findFlutter(controller.presentedViewController) { return presented }
        for child in controller.children { if let flutterController = findFlutter(child) { return flutterController } }
        return nil
      }
      func findMetal(_ layer: CALayer) -> CAMetalLayer? {
        if let metal = layer as? CAMetalLayer { return metal }
        for child in layer.sublayers ?? [] { if let metal = findMetal(child) { return metal } }
        return nil
      }
      let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
      guard let flutterController = windows.compactMap({ findFlutter($0.rootViewController) }).first else {
        result(["nativeMetalLayerPresent": false, "reason": "No active FlutterViewController"])
        return
      }
      let rootLayer = flutterController.view.layer
      guard let metalLayer = findMetal(rootLayer), let device = metalLayer.device else {
        result(["nativeMetalLayerPresent": false, "rootLayerClass": NSStringFromClass(type(of: rootLayer))])
        return
      }
      result(["nativeMetalLayerPresent": true,
              "layerClass": NSStringFromClass(type(of: metalLayer)),
              "metalDeviceName": device.name,
              "pixelFormat": Int(metalLayer.pixelFormat.rawValue),
              "drawableWidth": Double(metalLayer.drawableSize.width),
              "drawableHeight": Double(metalLayer.drawableSize.height)])
    }
#endif
  }
}
