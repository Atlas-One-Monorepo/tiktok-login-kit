import Flutter
import UIKit

public final class TikTokLoginIosPlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = TikTokLoginIosPlugin(
      hostApi: TikTokLoginHostApiImpl(),
      messenger: registrar.messenger()
    )
    TikTokLoginHostApiSetup.setUp(
      binaryMessenger: registrar.messenger(),
      api: instance.hostApi
    )
    registrar.addApplicationDelegate(instance)
    registrar.addSceneDelegate(instance)
    registrar.publish(instance)
  }

  init(hostApi: TikTokLoginHostApiImpl, messenger: FlutterBinaryMessenger? = nil) {
    self.hostApi = hostApi
    self.messenger = messenger
    super.init()
  }

  private let hostApi: TikTokLoginHostApiImpl
  private weak var messenger: FlutterBinaryMessenger?
  private var didTearDown = false

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    tearDown(binaryMessenger: registrar.messenger())
  }

  deinit {
    guard Thread.isMainThread else { return }
    tearDown(binaryMessenger: messenger)
  }

  private func tearDown(binaryMessenger: FlutterBinaryMessenger?) {
    precondition(Thread.isMainThread)
    guard !didTearDown else { return }
    didTearDown = true
    hostApi.clearForDetach()
    if let binaryMessenger {
      TikTokLoginHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    }
    messenger = nil
  }

  public func application(
    _ application: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    hostApi.handle(callbackURL: url)
  }

  public func application(
    _ application: UIApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([Any]) -> Void
  ) -> Bool {
    handle(userActivity: userActivity)
  }

  public func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) -> Bool {
    for context in URLContexts where hostApi.handle(callbackURL: context.url) {
      return true
    }
    return false
  }

  public func scene(_ scene: UIScene, continue userActivity: NSUserActivity) -> Bool {
    handle(userActivity: userActivity)
  }

  private func handle(userActivity: NSUserActivity) -> Bool {
    guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
          let url = userActivity.webpageURL
    else {
      return false
    }
    return hostApi.handle(callbackURL: url)
  }
}
