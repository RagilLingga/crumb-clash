import UIKit
import WebKit

/// Satu layar penuh berisi game. Berkas game ada di dalam aplikasi, jadi lawan bot bisa dimainkan tanpa internet.
final class GameViewController: UIViewController, WKNavigationDelegate, WKScriptMessageHandler {
    private var web: WKWebView!

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func loadView() {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        c.setURLSchemeHandler(GameFiles(), forURLScheme: "crumb")
        // Tombol "Bagikan kodenya" di game membuka menu berbagi iPhone.
        let bridge = "window.CrumbApp={bagikan:function(t){webkit.messageHandlers.bagikan.postMessage(String(t))}};"
        c.userContentController.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.userContentController.add(self, name: "bagikan")

        web = WKWebView(frame: .zero, configuration: c)
        web.navigationDelegate = self
        web.isOpaque = false
        web.backgroundColor = UIColor(named: "Latar")
        web.scrollView.backgroundColor = UIColor(named: "Latar")
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        view = web
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        start()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func start() {
        web.load(URLRequest(url: URL(string: "crumb://app/index.html")!))
    }

    /// iOS bisa menutup halaman saat memori penuh. Buka lagi daripada layar kosong.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        start()
    }

    /// Tautan keluar dibuka di Safari, bukan di dalam game.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let u = navigationAction.request.url, navigationAction.navigationType == .linkActivated, u.scheme != "crumb" else { return .allow }
        await UIApplication.shared.open(u)
        return .cancel
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "bagikan", let text = message.body as? String else { return }
        let a = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        a.popoverPresentationController?.sourceView = view
        a.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        present(a, animated: true)
    }
}

/// Mengirim Game/index.html ke halaman lewat alamat crumb://app/ supaya simpanan pemain tetap diingat.
final class GameFiles: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url, url.lastPathComponent == "index.html",
              let file = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Game"),
              let data = try? Data(contentsOf: file, options: .mappedIfSafe),
              let head = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                         headerFields: ["Content-Type": "text/html; charset=utf-8", "Content-Length": String(data.count)])
        else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        urlSchemeTask.didReceive(head)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
}
