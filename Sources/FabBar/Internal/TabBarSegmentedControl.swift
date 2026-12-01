import UIKit

/// A UISegmentedControl subclass customized for use as a tab bar replacement.
///
/// This subclass provides four key customizations:
///
/// 1. **Injected segment content**: Replaces the default segment labels with custom `TabItemContentView`
///    instances injected directly into each segment's view subtree. These views render via `draw(_:)` at
///    the current graphics context scale and support `NSCoding`, so the system accessibility popover
///    (which archives/unarchives segment content) gets crisp rendering at its native resolution.
///
/// 2. **Immediate glass effect on touch down**: By default, UISegmentedControl only shows
///    the interactive glass hover effect when dragging from the currently selected segment.
///    This subclass overrides touch handling to move the indicator immediately on touch down,
///    which triggers the glass effect animation for any segment tap—matching the behavior
///    of UITabBar. The actual selection change is deferred until touch up via `sendActions(for:)`.
///
/// 3. **Accent crossfade** (fork daWallet): each segment has a base (inactive) and an accent
///    (active, filled icon) content view. The accent view of the selected segment fades in as
///    soon as `selectedSegmentIndex` changes — on touch down — and the rest fade out.
///    Upstream masked the accent views to the glass indicator tracked with a `CADisplayLink`,
///    but on iOS 26 the lifted lens doesn't report its position while the finger is down, so
///    the filled icon stayed on the old tab and swapped abruptly on release (a visible blink).
///
/// 4. **Reselection callback**: Notifies when user taps an already-selected segment.
@available(iOS 26.0, *)
final class TabBarSegmentedControl: UISegmentedControl {
    /// The segment index before touch began, used to restore on cancel and detect actual changes.
    private var originalIndex: Int?

    /// Tag used to identify injected content views within segments.
    private static let injectedViewTag = 7_777
    /// Tag used to identify accent (active-colored) content views within segments.
    private static let accentViewTag = 7_778

    /// Stored tab content views to inject into segments (always inactive color).
    private var contentViews: [TabItemContentView] = []
    /// Accent-colored duplicates (filled icon), visible only on the selected segment.
    private var accentContentViews: [TabItemContentView] = []

    /// Duration of the base ↔ accent crossfade when the selection changes.
    private static let crossfadeDuration: TimeInterval = 0.18

    /// Selection already reflected by the content views, to animate only real changes.
    private var renderedSelectedIndex: Int?

    override var selectedSegmentIndex: Int {
        didSet {
            if selectedSegmentIndex != oldValue { updateSelectionVisuals(animated: true) }
        }
    }

    /// Tint color for the selected/highlighted tab's content view.
    /// Set to a concrete color (not the dynamic `.tintColor`) to avoid auto-dimming during sheet presentation.
    var activeTintColor: UIColor = .tintColor {
        // Solo ante cambios reales: updateUIView reasigna en cada render de
        // SwiftUI y sin el guard cada pasada re-tintaba las 8 content views.
        didSet { if activeTintColor != oldValue { updateContentViewColors() } }
    }

    /// Tint color for unselected tab content views.
    var inactiveTintColor: UIColor = .label {
        didSet { if inactiveTintColor != oldValue { updateContentViewColors() } }
    }

    /// Called when user taps the already-selected segment.
    var onReselect: ((Int) -> Void)?

    override init(items: [Any]?) {
        super.init(items: items)
        // Note: .tabBar trait doesn't affect VoiceOver announcements on UISegmentedControl,
        // but it's set here for semantic correctness since this control functions as a tab bar.
        accessibilityTraits = .tabBar
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        hideSegmentBackgrounds()
        hideDefaultLabels()
        injectContentViewsIfNeeded()
        updateContentViewColors()
        updateSelectionVisuals(animated: false)
    }

    override func didAddSubview(_ subview: UIView) {
        super.didAddSubview(subview)
        // UISegmentedControl may recreate labels on layout; hide them immediately.
        hideLabelsRecursively(in: subview)
        // Backgrounds too: if the control rebuilds its background images (e.g.
        // after a selectedSegmentTintColor change) they must never paint a frame
        // before layoutSubviews hides them — that flash reads as icon flicker.
        if subview is UIImageView {
            subview.alpha = 0
        }
    }

    // MARK: - Content View Injection

    /// Configures the tab content views to be injected into each segment's view subtree.
    /// Base views are always inactive-colored; accent views are always active-colored and
    /// visible only on the selected segment (see `updateSelectionVisuals`).
    func configureContentViews(_ baseViews: [TabItemContentView], accentViews: [TabItemContentView]) {
        renderedSelectedIndex = nil

        // Remove previously injected views from segment subtrees.
        // Uses tag-based lookup so this works even if segments were rebuilt
        // (the old tagged views will have been removed with their parent segments).
        for segmentView in findSegmentViews() {
            segmentView.viewWithTag(Self.injectedViewTag)?.removeFromSuperview()
            segmentView.viewWithTag(Self.accentViewTag)?.removeFromSuperview()
        }
        contentViews = baseViews
        accentContentViews = accentViews
        setNeedsLayout()
    }

    /// Finds each internal segment view and injects base + accent `TabItemContentView`s as subviews.
    private func injectContentViewsIfNeeded() {
        let segmentViews = findSegmentViews()
        guard segmentViews.count == contentViews.count,
              segmentViews.count == accentContentViews.count else { return }

        for (index, segmentView) in segmentViews.enumerated() {
            // Base (inactive) content view
            if segmentView.viewWithTag(Self.injectedViewTag) == nil {
                let contentView = contentViews[index]
                contentView.tag = Self.injectedViewTag
                contentView.translatesAutoresizingMaskIntoConstraints = false
                segmentView.addSubview(contentView)

                NSLayoutConstraint.activate([
                    contentView.centerXAnchor.constraint(equalTo: segmentView.centerXAnchor),
                    contentView.centerYAnchor.constraint(equalTo: segmentView.centerYAnchor),
                    contentView.widthAnchor.constraint(equalToConstant: contentView.intrinsicContentSize.width),
                    contentView.heightAnchor.constraint(equalToConstant: contentView.intrinsicContentSize.height),
                ])
            }

            // Accent (active) content view on top, shown only while selected
            if segmentView.viewWithTag(Self.accentViewTag) == nil {
                let accentView = accentContentViews[index]
                accentView.tag = Self.accentViewTag
                accentView.translatesAutoresizingMaskIntoConstraints = false
                segmentView.addSubview(accentView)

                NSLayoutConstraint.activate([
                    accentView.centerXAnchor.constraint(equalTo: segmentView.centerXAnchor),
                    accentView.centerYAnchor.constraint(equalTo: segmentView.centerYAnchor),
                    accentView.widthAnchor.constraint(equalToConstant: accentView.intrinsicContentSize.width),
                    accentView.heightAnchor.constraint(equalToConstant: accentView.intrinsicContentSize.height),
                ])

                // Hidden until updateSelectionVisuals reveals the selected one.
                accentView.alpha = 0
            }
        }
    }

    // MARK: - Content View Colors

    /// Sets base content views to inactive color and accent content views to active color.
    /// Which of the two is visible is decided by `updateSelectionVisuals`.
    private func updateContentViewColors() {
        for contentView in contentViews {
            contentView.tintColor = inactiveTintColor
        }
        for accentView in accentContentViews {
            accentView.tintColor = activeTintColor
        }
    }

    // MARK: - Segment Discovery

    /// Recursively finds the internal UISegment views within the control's hierarchy.
    /// In iOS 26, segments are nested several levels deep inside container views.
    private func findSegmentViews() -> [UIView] {
        var segments: [UIView] = []
        findSegments(in: self, results: &segments)
        return segments.sorted { $0.frame.origin.x < $1.frame.origin.x }
    }

    private func findSegments(in view: UIView, results: inout [UIView]) {
        for subview in view.subviews {
            if String(describing: type(of: subview)) == "UISegment" {
                results.append(subview)
            } else {
                findSegments(in: subview, results: &results)
            }
        }
    }

    // MARK: - Label Hiding

    /// Hides all default UILabels recursively within the segmented control.
    /// Skips labels inside our injected content views (identified by parent tag).
    private func hideDefaultLabels() {
        hideLabelsRecursively(in: self)
    }

    private func hideLabelsRecursively(in view: UIView) {
        if let label = view as? UILabel,
           label.superview?.tag != Self.injectedViewTag,
           label.superview?.tag != Self.accentViewTag {
            label.isHidden = true
        }
        for subview in view.subviews {
            hideLabelsRecursively(in: subview)
        }
    }

    // MARK: - Background Image Hiding

    /// Hides all segment background and separator images.
    ///
    /// UISegmentedControl uses UIImageView subviews for backgrounds, separators,
    /// and selection indicators. We hide all of them because:
    /// - The glass effect comes from UIGlassEffect on the parent view, not from these images
    /// - Segmented control comes with a default background tint which we don't want to mimic the standard tab bar appearance
    private func hideSegmentBackgrounds() {
        for subview in subviews where subview is UIImageView {
            subview.alpha = 0
        }
    }

    // MARK: - Selection Crossfade

    /// Shows the accent (filled) view of the selected segment and the base (outline) view of
    /// the rest. Animated on selection changes; instant on layout so nothing ever blinks.
    private func updateSelectionVisuals(animated: Bool) {
        guard contentViews.count == accentContentViews.count else { return }
        let selected = selectedSegmentIndex
        if !animated, renderedSelectedIndex == selected { return }
        renderedSelectedIndex = selected

        let apply = {
            for index in self.contentViews.indices {
                let isSelected = index == selected
                self.accentContentViews[index].alpha = isSelected ? 1 : 0
                self.contentViews[index].alpha = isSelected ? 0 : 1
            }
        }

        if animated, window != nil {
            UIView.animate(
                withDuration: Self.crossfadeDuration,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseOut],
                animations: apply
            )
        } else {
            apply()
        }
    }

    // MARK: - Touch Handling

    private func segmentIndex(at point: CGPoint) -> Int {
        guard numberOfSegments > 0 else { return 0 }
        let segmentWidth = bounds.width / CGFloat(numberOfSegments)
        return min(max(Int(point.x / segmentWidth), 0), numberOfSegments - 1)
    }

    /// Whether to override `selectedSegmentIndex` on touch down for immediate glass indicator movement.
    /// Disabled for accessibility content sizes because it interferes with the segment popover behavior.
    private var shouldMoveIndicatorOnTouchDown: Bool {
        !traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else {
            super.touchesBegan(touches, with: event)
            return
        }

        let newIndex = segmentIndex(at: touch.location(in: self))

        if shouldMoveIndicatorOnTouchDown {
            originalIndex = selectedSegmentIndex
            selectedSegmentIndex = newIndex
        }

        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else {
            super.touchesMoved(touches, with: event)
            return
        }

        let newIndex = segmentIndex(at: touch.location(in: self))

        if shouldMoveIndicatorOnTouchDown && selectedSegmentIndex != newIndex {
            selectedSegmentIndex = newIndex
        }

        super.touchesMoved(touches, with: event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if shouldMoveIndicatorOnTouchDown, let originalIndex {
            if selectedSegmentIndex != originalIndex {
                sendActions(for: .valueChanged)
            } else {
                onReselect?(selectedSegmentIndex)
            }
        }
        originalIndex = nil
        super.touchesEnded(touches, with: event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if shouldMoveIndicatorOnTouchDown, let originalIndex {
            selectedSegmentIndex = originalIndex
        }
        originalIndex = nil
        super.touchesCancelled(touches, with: event)
    }
}
