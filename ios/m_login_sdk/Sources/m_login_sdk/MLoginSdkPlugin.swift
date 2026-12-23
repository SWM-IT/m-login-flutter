import AuthenticationServices
import SafariServices
import Flutter
import UIKit

// For details on the migration see https://docs.flutter.dev/release/breaking-changes/uiscenedelegate#migrate-a-flutter-plugin
public class MLoginSdkPlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "m_login_sdk", binaryMessenger: registrar.messenger())
        let instance = MLoginSdkPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
        registrar.addSceneDelegate(instance)
    }
    
    private var presentationProviderStorage: Any?

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if call.method == "authenticate" {
            let url = URL(string: (call.arguments as! Dictionary<String, AnyObject>)["url"] as! String)!
            let callbackURLScheme = (call.arguments as! Dictionary<String, AnyObject>)["callbackUrlScheme"] as! String
            let ephemeral = (call.arguments as! Dictionary<String, AnyObject>)["ephemeral"] as? Bool

            // The session MUST be stored by us somewhere. If not, it will be ARC released immediately
            // after we call `start` on it.
            // Then released once the sessions concludes.
            var sessionToKeepAlive: Any? = nil
            
            let completionHandler = {  (url: URL?, err: Error?) in
                sessionToKeepAlive = nil
                
                guard err == nil else {
                    processError(err!, result)
                    return
                }
                
                result(url!.absoluteString)
            }
            
            if #available(iOS 12, *) {
                let session = ASWebAuthenticationSession(url: url, callbackURLScheme: callbackURLScheme, completionHandler: completionHandler)
                
                if #available(iOS 13, *) {
                    session.prefersEphemeralWebBrowserSession = ephemeral ?? false
                    let provider = PresentationContextProvider()
                    presentationProviderStorage = provider
                    session.presentationContextProvider = provider
                }
                
                session.start()
                sessionToKeepAlive = session
            } else if #available(iOS 11, *) {
                let session = SFAuthenticationSession(url: url, callbackURLScheme: callbackURLScheme, completionHandler: completionHandler)
                session.start()
                sessionToKeepAlive = session
            } else {
                result(FlutterError(code: "FAILED", message: "This plugin does currently not support iOS lower than iOS 11" , details: nil))
            }
        } else {
            result(FlutterMethodNotImplemented)
        }
    }
    
    
}

fileprivate func processError(_ err: Error, _ result: FlutterResult){
    if #available(iOS 12, *) {
        if case ASWebAuthenticationSessionError.canceledLogin = err {
            result(FlutterError(code: "CANCELED", message: "User canceled login", details: nil))
            return
        }
    }
    
    if #available(iOS 11, *) {
        if case SFAuthenticationError.canceledLogin = err {
            result(FlutterError(code: "CANCELED", message: "User canceled login", details: nil))
            return
        }
    }
    
    result(FlutterError(code: "UNKNOWN", message: err.localizedDescription, details: nil))
}

// ASWebAuthenticationSession holds its provider weakly, so the plugin instance retains it.
// Works with both the UIScene and the legacy AppDelegate-window lifecycle.
@available(iOS 13, *)
private final class PresentationContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes
            .sorted { $0.activationState.rawValue < $1.activationState.rawValue }
            .flatMap { $0.windows }
        if let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first {
            return window
        }
        if let window = UIApplication.shared.delegate?.window ?? nil {
            return window
        }
        return ASPresentationAnchor()
    }
}
