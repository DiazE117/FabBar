import SwiftUI
import UIKit

/// A UIViewRepresentable that wraps a TabBarSegmentedControl for tab bar functionality.
/// Tab content (icon + label) is injected directly into each segment's view subtree so that
/// the glass magnification effect applies to the content. SF Symbols remain vector-based
/// and scale at any resolution, avoiding rasterization issues in accessibility popovers.
@available(iOS 26.0, *)
struct FabBarRepresentable<Value: Hashable>: UIViewRepresentable {
    var tabs: [FabBarTab<Value>]
    var action: FabBarAction

    @Binding var activeTab: Value

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> GlassTabBarView {
        let images = tabs.compactMap { _ in
            UIImage(systemName: "circle")
        }
        let control = TabBarSegmentedControl(items: images)
        control.showsLargeContentViewer = false
        let selectedIndex = tabs.firstIndex { $0.value == activeTab } ?? 0
        control.selectedSegmentIndex = selectedIndex

        configureSegmentContent(on: control)
        // Dynamic provider asignado UNA sola vez: UIKit lo re-resuelve solo al
        // cambiar de estilo. Reasignarlo en cada updateUIView (upstream) creaba
        // un UIColor nuevo por render y el control reconstruía sus fondos e
        // indicador de vidrio — el parpadeo de iconos al cambiar de tab.
        control.selectedSegmentTintColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? .label.withAlphaComponent(0.15)
                : .label.withAlphaComponent(0.08)
        }

        control.addTarget(context.coordinator, action: #selector(context.coordinator.tabSelected(_:)), for: .valueChanged)

        // Handle reselection (tapping already-selected segment)
        let coordinator = context.coordinator
        control.onReselect = { [weak coordinator] index in
            guard let coordinator else { return }
            if index >= 0 && index < coordinator.parent.tabs.count {
                coordinator.parent.tabs[index].onReselect?()
            }
        }

        // Wrap in glass tab bar view with segmented control and FAB
        let container = GlassTabBarView(
            segmentedControl: control,
            tabCount: tabs.count,
            action: action
        )

        return container
    }

    func updateUIView(_ uiView: GlassTabBarView, context: Context) {
        context.coordinator.parent = self

        let control = uiView.segmentedControl

        // Sync segments when tabs change (count, order, or identity)
        let currentTabValues = tabs.map(\.value)
        if currentTabValues != context.coordinator.previousTabValues {
            context.coordinator.previousTabValues = currentTabValues

            // Rebuild all segments — configureSegmentContent replaces all
            // injected content views anyway, so incremental patching adds
            // complexity without benefit.
            control.removeAllSegments()
            for _ in tabs {
                control.insertSegment(
                    with: UIImage(systemName: "circle"),
                    at: control.numberOfSegments,
                    animated: false
                )
            }

            configureSegmentContent(on: control)
            uiView.updateTabCount(tabs.count)
        }

        let newIndex = tabs.firstIndex { $0.value == activeTab } ?? 0
        if control.selectedSegmentIndex != newIndex {
            control.selectedSegmentIndex = newIndex
        }

        // daWallet (fork): la tab activa va en negro y las demás en gris, en vez
        // del tintColor heredado (que caía a systemBlue). Colores concretos, no
        // dinámicos: ver la nota de `daWalletTexto` en Constants.
        control.activeTintColor = .daWalletTexto
        control.inactiveTintColor = .daWalletTextoSuave
    }

    /// Sets accessibility titles, injects content views, and configures segment widths.
    private func configureSegmentContent(on control: TabBarSegmentedControl) {
        for (index, tab) in tabs.enumerated() {
            control.setTitle(tab.title, forSegmentAt: index)
        }

        // Content views use draw(_:) rendering with NSCoding support, so when the
        // accessibility popover archives/unarchives them they hide (via init(coder:)),
        // letting the native segment labels render crisply at popover scale.
        // Two views per segment: base (inactive) underneath, accent (active) on top
        // masked to the glass indicator position.
        // La capa accent es justo la que se ve bajo el indicador, así que dibujarla
        // con el icono "seleccionado" basta para el patrón contorno→relleno: la
        // máscara del indicador lo revela sola, sin animación extra ni redibujos
        // al cambiar de tab.
        let baseViews = tabs.map { makeContentView(for: $0, selected: false) }
        let accentViews = tabs.map { makeContentView(for: $0, selected: true) }
        control.configureContentViews(baseViews, accentViews: accentViews)

        // Fixed width for every segment: the pill keeps its intrinsic size and
        // stays leading-aligned instead of stretching to meet the FAB.
        for index in 0..<tabs.count {
            control.setWidth(Constants.segmentWidth, forSegmentAt: index)
        }

        // Without this the control would still be stretched by the surrounding
        // constraints: a fixed segment width sets the intrinsic size, but only a
        // high hugging priority makes that size win over the available space.
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    /// - Parameter selected: dibuja la variante de tab activa. Cuando la tab no
    ///   declara una, cae en la de siempre y ambas capas quedan idénticas — que
    ///   es el comportamiento del upstream.
    private func makeContentView(for tab: FabBarTab<Value>, selected: Bool) -> TabItemContentView {
        if let imageName = tab.image {
            let nombre = (selected ? tab.selectedImage : nil) ?? imageName
            return TabItemContentView(title: tab.title, imageName: nombre, imageBundle: tab.imageBundle)
        } else {
            let nombre = (selected ? tab.selectedSystemImage : nil) ?? (tab.systemImage ?? "")
            return TabItemContentView(title: tab.title, symbolName: nombre)
        }
    }

    @MainActor
    class Coordinator: NSObject {
        var parent: FabBarRepresentable<Value>
        var previousTabValues: [Value]

        init(parent: FabBarRepresentable<Value>) {
            self.parent = parent
            self.previousTabValues = parent.tabs.map(\.value)
        }

        @objc func tabSelected(_ control: UISegmentedControl) {
            let index = control.selectedSegmentIndex
            if index >= 0 && index < parent.tabs.count {
                parent.activeTab = parent.tabs[index].value
            }
        }
    }
}
