import SwiftUI
import WebKit

/// Hosts the standalone game bundle (game/index.html, copied into the app at
/// build time) in a full-screen WKWebView. No ads, IAP or Capacitor plugins:
/// this app exists only to play-test the game on a simulator or device.
struct GameView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.userContentController.add(context.coordinator, name: "log")

        // Forward console.log/warn/error to the Xcode console for debugging.
        let consoleBridge = """
        (function(){
          ['log','warn','error'].forEach(function(level){
            var orig = console[level];
            console[level] = function(){
              try { window.webkit.messageHandlers.log.postMessage(level + ': ' +
                Array.prototype.map.call(arguments, String).join(' ')); } catch(e) {}
              orig.apply(console, arguments);
            };
          });
          window.addEventListener('error', function(e){
            try { window.webkit.messageHandlers.log.postMessage('error: ' + e.message); } catch(_) {}
          });
        })();
        """
        config.userContentController.addUserScript(
            WKUserScript(source: consoleBridge, injectionTime: .atDocumentStart, forMainFrameOnly: true)
        )

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 13 / 255, green: 8 / 255, blue: 32 / 255, alpha: 1)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.pinchGestureRecognizer?.isEnabled = false
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        #endif

        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "game") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            webView.loadHTMLString(
                "<body style='background:#0d0820;color:#fff;font:20px -apple-system;padding:40px'>" +
                "game/index.html missing from bundle. Run <code>node build-standalone.mjs</code> in <code>game/</code> and rebuild.</body>",
                baseURL: nil)
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            print("[game] \(message.body)")
        }
    }
}
