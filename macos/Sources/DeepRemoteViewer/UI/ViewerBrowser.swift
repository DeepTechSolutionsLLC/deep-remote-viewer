import AppKit

struct ViewerBrowser: Identifiable, Equatable {
    let id: String
    let name: String
    let appURL: URL

    static func installed() -> [ViewerBrowser] {
        let urls = NSWorkspace.shared.urlsForApplications(toOpen: URL(string: "https://example.org")!)
        var seen = Set<String>()
        return urls.compactMap { url -> ViewerBrowser? in
            // Some developer tools register as link handlers for internal previews.
            guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier,
                  bundle.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String != "public.app-category.developer-tools",
                  seen.insert(id).inserted else { return nil }
            let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                ?? url.deletingPathExtension().lastPathComponent
            return ViewerBrowser(id: id, name: name, appURL: url)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

enum AppAppearance: String, CaseIterable {
    case system, light, dark

    var appKitAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

struct ViewerPreferences {
    var defaults: UserDefaults = .standard

    var appearance: AppAppearance {
        get { defaults.string(forKey: "AppAppearance").flatMap(AppAppearance.init(rawValue:)) ?? .system }
        nonmutating set { defaults.set(newValue.rawValue, forKey: "AppAppearance") }
    }

    var browserID: String? {
        get { defaults.string(forKey: "ViewerBrowserID") }
        nonmutating set { defaults.set(newValue, forKey: "ViewerBrowserID") }
    }

    var reuseWindow: Bool {
        get { defaults.object(forKey: "ReuseViewerWindow") as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: "ReuseViewerWindow") }
    }

    // Resolve for every connection, including menu-bar connections before the hub opens.
    // An unavailable explicit choice must never silently send the URL to a different app.
    func target(
        for url: URL,
        installed: () -> [ViewerBrowser] = ViewerBrowser.installed,
        systemDefault: (URL) -> URL? = { NSWorkspace.shared.urlForApplication(toOpen: $0) }
    ) -> URL? {
        if let browserID { return installed().first { $0.id == browserID }?.appURL }
        return systemDefault(url)
    }
}
