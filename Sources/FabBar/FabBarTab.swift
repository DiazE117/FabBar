import Foundation

/// A tab configuration for FabBar.
///
/// Each tab represents an item in the tab bar with an icon and title.
/// The tab is identified by a generic `Value` type that must conform to `Hashable`.
@available(iOS 26.0, *)
public struct FabBarTab<Value: Hashable>: Identifiable {
    public var id: Value { value }

    /// The tab identifier.
    public let value: Value

    /// The title displayed below the icon.
    public let title: String

    /// The SF Symbol name for the icon. Used when `image` is nil.
    public let systemImage: String?

    /// The custom image name from a bundle. Takes precedence over `systemImage` when set.
    public let image: String?

    /// The bundle containing the custom image. Defaults to `.main` if not specified.
    public let imageBundle: Bundle?

    /// The SF Symbol drawn while the tab is selected. Falls back to `systemImage` when nil.
    ///
    /// Fork daWallet: sirve para el patrón clásico de iOS —contorno al estar
    /// inactiva, relleno al estar activa— que el upstream no contemplaba porque
    /// asumía un solo icono por tab.
    public let selectedSystemImage: String?

    /// The custom image drawn while the tab is selected. Falls back to `image` when nil.
    public let selectedImage: String?

    /// Called when the user taps this tab while it's already selected.
    /// Useful for scroll-to-top or similar behaviors.
    public let onReselect: (() -> Void)?

    /// Creates a tab with an SF Symbol icon.
    ///
    /// - Parameters:
    ///   - value: The tab identifier.
    ///   - title: The title displayed below the icon.
    ///   - systemImage: The SF Symbol name for the icon.
    ///   - selectedSystemImage: The SF Symbol drawn while selected. Defaults to `systemImage`.
    ///   - onReselect: Called when the user taps this tab while it's already selected.
    public init(
        value: Value,
        title: String,
        systemImage: String,
        selectedSystemImage: String? = nil,
        onReselect: (() -> Void)? = nil
    ) {
        self.value = value
        self.title = title
        self.systemImage = systemImage
        self.image = nil
        self.imageBundle = nil
        self.selectedSystemImage = selectedSystemImage
        self.selectedImage = nil
        self.onReselect = onReselect
    }

    /// Creates a tab with a custom image from a bundle.
    ///
    /// - Parameters:
    ///   - value: The tab identifier.
    ///   - title: The title displayed below the icon.
    ///   - image: The custom image name.
    ///   - selectedImage: The custom image drawn while selected. Defaults to `image`.
    ///   - imageBundle: The bundle containing the image. Defaults to `.main`.
    ///   - onReselect: Called when the user taps this tab while it's already selected.
    public init(
        value: Value,
        title: String,
        image: String,
        selectedImage: String? = nil,
        imageBundle: Bundle? = nil,
        onReselect: (() -> Void)? = nil
    ) {
        self.value = value
        self.title = title
        self.systemImage = nil
        self.image = image
        self.imageBundle = imageBundle ?? .main
        self.selectedSystemImage = nil
        self.selectedImage = selectedImage
        self.onReselect = onReselect
    }
}
