import AVFoundation
import Speech
import SwiftUI
import UIKit
import WebKit

struct WebViewContainer: UIViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false

        loadBundledApp(into: webView)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // State and persistence live entirely inside the bundled web app (localStorage).
    }

    private func loadBundledApp(into webView: WKWebView) {
        guard let indexURL = Bundle.main.url(forResource: "index", withExtension: "html"),
              let resourceURL = Bundle.main.resourceURL else {
            return
        }
        webView.loadFileURL(indexURL, allowingReadAccessTo: resourceURL)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            if url.isFileURL || url.scheme == "about" || url.scheme == "blob" || url.scheme == "data" {
                decisionHandler(.allow)
                return
            }

            if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }

            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            guard type == .microphone else {
                decisionHandler(.deny)
                return
            }

            // Fail gracefully when es-ES speech recognition is unavailable on the device.
            let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "es-ES"))
            guard recognizer != nil else {
                decisionHandler(.deny)
                return
            }

            let session = AVAudioSession.sharedInstance()
            switch session.recordPermission {
            case .granted:
                Self.ensureSpeechAuthorization(decisionHandler: decisionHandler)
            case .denied:
                decisionHandler(.deny)
            case .undetermined:
                session.requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        if granted {
                            Self.ensureSpeechAuthorization(decisionHandler: decisionHandler)
                        } else {
                            decisionHandler(.deny)
                        }
                    }
                }
            @unknown default:
                decisionHandler(.deny)
            }
        }

        private static func ensureSpeechAuthorization(
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            switch SFSpeechRecognizer.authorizationStatus() {
            case .authorized:
                Self.activatePlayAndRecordSession()
                decisionHandler(.grant)
            case .notDetermined:
                SFSpeechRecognizer.requestAuthorization { status in
                    DispatchQueue.main.async {
                        if status == .authorized {
                            Self.activatePlayAndRecordSession()
                            decisionHandler(.grant)
                        } else {
                            decisionHandler(.deny)
                        }
                    }
                }
            case .denied, .restricted:
                decisionHandler(.deny)
            @unknown default:
                decisionHandler(.deny)
            }
        }

        private static func activatePlayAndRecordSession() {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(
                .playAndRecord,
                mode: .spokenAudio,
                options: [.defaultToSpeaker, .allowBluetooth, .duckOthers]
            )
            try? session.setActive(true)
        }
    }
}
