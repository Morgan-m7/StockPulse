import UIKit
import WebKit

/// 本地「盘口脉冲」服务地址。默认指向局域网内的电脑（可在 App 内长按标题修改）。
final class AppConfig {
    static let defaultServerURL = "http://192.168.1.100:8766"
    static let serverKey = "pulse_server_url"
    static let lastSiteKey = "pulse_last_site"

    static var serverURL: String {
        get { UserDefaults.standard.string(forKey: serverKey) ?? defaultServerURL }
        set { UserDefaults.standard.set(newValue, forKey: serverKey) }
    }

    /// 首页：优先用上次保存的服务器，其次内置离线页（file://）。
    static var startURL: URL {
        if let s = UserDefaults.standard.string(forKey: lastSiteKey), let u = URL(string: s), !s.isEmpty {
            return u
        }
        return embeddedURL
    }

    static var embeddedURL: URL {
        // 内置离线页随包分发（bundle/resources/web/index.html）
        if let u = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "resources/web") {
            return u
        }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("web", isDirectory: true)
        return dir.appendingPathComponent("index.html")
    }
}

final class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    private var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.03, green: 0.05, blue: 0.10, alpha: 1)

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress))
        longPress.minimumPressDuration = 1.0
        view.addGestureRecognizer(longPress)

        loadStart()
    }

    /// 统一加载入口：file:// 走 loadFileURL，http(s) 走普通请求
    private func loadStart() {
        let u = AppConfig.startURL
        if u.isFileURL {
            webView.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent())
        } else {
            webView.load(URLRequest(url: u))
        }
    }

    // MARK: - WKWebView delegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let s = webView.url?.absoluteString ?? ""
        if s.hasPrefix("http") {
            UserDefaults.standard.set(s, forKey: AppConfig.lastSiteKey)
        }
    }

    /// JS alert / confirm 映射为原生弹窗
    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        let alert = UIAlertController(title: "盘口脉冲", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好的", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = UIAlertController(title: "盘口脉冲", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }

    /// 站外域名不弹出额外提示，直接放行
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        decisionHandler(.allow)
    }

    // MARK: - 长按修改服务器地址

    @objc private func handleLongPress(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        let alert = UIAlertController(title: "服务器地址", message: "长按设置「盘口脉冲」服务端地址", preferredStyle: .alert)
        alert.addTextField { tf in
            tf.keyboardType = .URL
            tf.text = AppConfig.serverURL
            tf.placeholder = "http://192.168.1.100:8766"
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "保存", style: .default) { [weak self] _ in
            guard let text = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return }
            let urlStr = text.hasPrefix("http") ? text : "http://" + text
            AppConfig.serverURL = urlStr
            guard let url = URL(string: urlStr) else { return }
            UserDefaults.standard.set(url.absoluteString, forKey: AppConfig.lastSiteKey)
            self?.webView.load(URLRequest(url: url))
        })
        alert.addAction(UIAlertAction(title: "离线页", style: .default) { [weak self] _ in
            UserDefaults.standard.removeObject(forKey: AppConfig.lastSiteKey)
            self?.webView.loadFileURL(AppConfig.embeddedURL, allowingReadAccessTo: AppConfig.embeddedURL.deletingLastPathComponent())
        })
        present(alert, animated: true)
    }
}
