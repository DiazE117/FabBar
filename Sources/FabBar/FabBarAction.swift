import Foundation

/// Configuration for the floating action button (FAB) in FabBar.
///
/// The FAB appears as a circular glass button next to the tab items,
/// morphing with the iOS 26 glass effect.
@available(iOS 26.0, *)
public struct FabBarAction {
    /// The SF Symbol name for the button icon. Empty when `image` is set.
    public let systemImage: String

    /// The custom image name from a bundle. Takes precedence over `systemImage` when set.
    ///
    /// Fork daWallet: el "+" es un SVG propio en `Assets.xcassets/Iconos`, a juego con
    /// los iconos de las tabs. Ojo, un imageset normal ignora la `SymbolConfiguration`
    /// —y con ella `Constants.fabIconPointSize`—, así que su tamaño lo manda el
    /// `width`/`height` del SVG.
    public let image: String?

    /// The bundle containing the custom image. Defaults to `.main` if not specified.
    public let imageBundle: Bundle?

    /// The accessibility label for VoiceOver users.
    public let accessibilityLabel: String

    /// The action to perform when the button is tapped.
    public let action: () -> Void

    /// Creates a floating action button configuration.
    ///
    /// - Parameters:
    ///   - systemImage: The SF Symbol name for the button icon.
    ///   - accessibilityLabel: The accessibility label for VoiceOver users.
    ///   - action: The action to perform when the button is tapped.
    public init(
        systemImage: String,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.image = nil
        self.imageBundle = nil
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    /// Creates a floating action button configuration with a custom image.
    ///
    /// - Parameters:
    ///   - image: The custom image name.
    ///   - imageBundle: The bundle containing the image. Defaults to `.main`.
    ///   - accessibilityLabel: The accessibility label for VoiceOver users.
    ///   - action: The action to perform when the button is tapped.
    public init(
        image: String,
        imageBundle: Bundle? = nil,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) {
        self.systemImage = ""
        self.image = image
        self.imageBundle = imageBundle ?? .main
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }
}
