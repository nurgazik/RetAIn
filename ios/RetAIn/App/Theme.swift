import SwiftUI
import UIKit

/// App-only part of the v2 look (D100): the native navigation bar's titles.
enum Theme {
    /// Large titles in bold New York, inline titles in SF Pro semibold, both in ink; the bar itself stays native.
    static func applyNavigationBar() {
        let ink = UIColor(Color.ink)
        let large = UIFont.systemFont(ofSize: 34, weight: .bold)
        let serif = large.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: 34) } ?? large
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: serif), .foregroundColor: ink]
        bar.titleTextAttributes = [.font: UIFont.systemFont(ofSize: 17, weight: .semibold), .foregroundColor: ink]
    }
}
