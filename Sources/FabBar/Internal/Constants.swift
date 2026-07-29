import os
import UIKit

/// Centralized constants for FabBar components.
///
/// All magic numbers are documented here with rationale for their values.
@available(iOS 26.0, *)
enum Constants {
    // MARK: - Bar Dimensions

    /// Height of the entire tab bar.
    ///
    /// Upstream son 62, el alto del tab bar estándar de iOS. Aquí se bajó: la
    /// píldora ya no ocupa todo el ancho ni lleva rótulos, así que con 62 se
    /// veía inflada de alto para lo poco que contiene.
    ///
    /// Manda sobre dos cosas más: el FAB es cuadrado sobre este valor —encoge
    /// con la barra— y el margen inferior que se inyecta a las vistas se
    /// recalcula solo (`barHeight + bottomPadding`), así que el contenido no
    /// queda con aire de sobra. No bajar de 44: es el mínimo tocable de la HIG.
    static let barHeight: CGFloat = 54

    /// Spacing between the segmented control and FAB.
    static let fabSpacing: CGFloat = 8

    // MARK: - Layout Padding

    /// Horizontal padding for FabBar positioning.
    static let horizontalPadding: CGFloat = 21

    /// Bottom padding for FabBar positioning.
    /// Provides clearance above the home indicator.
    static let bottomPadding: CGFloat = 21

    /// Padding inside the glass container around the segmented control.
    static let contentPadding: CGFloat = 2

    // MARK: - Icon Sizing

    /// Point size for tab bar icons (SF Symbols).
    ///
    /// Ajusta AQUÍ el tamaño de los iconos de las tabs. Upstream son 18, pensados
    /// para acompañar una etiqueta; nuestras tabs son solo icono dentro de una
    /// píldora ya estrecha, así que pesaban demasiado.
    static let tabIconPointSize: CGFloat = 15

    /// Point size for the FAB button icon.
    static let fabIconPointSize: CGFloat = 20

    /// Fixed size for the icon image view container.
    /// Provides consistent touch target and visual alignment.
    ///
    /// Tiene que seguir a `tabIconPointSize`: si se queda grande, el icono encoge
    /// pero conserva su hueco y los cuatro se ven más separados en vez de más
    /// pequeños. El área tocable no depende de esto —la marca cada segmento—,
    /// así que reducirlo no la empeora.
    static let iconViewSize: CGFloat = 24

    // MARK: - Typography

    /// Font size for tab item titles.
    /// Matches Apple HIG recommendations for tab bar labels.
    static let tabTitleFontSize: CGFloat = 10


    // MARK: - Segment Sizing

    /// Fixed width of every segment, whatever the tab count.
    ///
    /// Upstream this only applied with fewer than 3 tabs; with 3+ the segments
    /// auto-distributed and the pill stretched all the way to the FAB. This fork
    /// keeps the pill at its intrinsic size and leading-aligned, so it only takes
    /// the room it needs. Our tabs are icon-only, so 98pt (sized for a label)
    /// left far too much air around each icon.
    ///
    /// Ajusta AQUÍ el ancho de la píldora de tabs: el total es este valor por el
    /// número de tabs, más `contentPadding` a cada lado.
    static let segmentWidth: CGFloat = 56

}

/// Logger for FabBar warnings and diagnostics.
let fabBarLogger = Logger(subsystem: "com.ryanashcraft.FabBar", category: "FabBar")

// MARK: - Colores de marca (fork)
//
// El fork nació con la paleta de CoFinance (terciario dorado #D7CDB4 sobre
// #161616). Se retiró al pasar el tab bar al rediseño de daWallet: dejarla
// habría significado dos paletas conviviendo en el mismo archivo, y el dorado
// era lo último que quedaba de la otra marca.

extension UIColor {
    // Espejo de `Tema.texto` y `Tema.textoSuave`.
    //
    // Fijos y NO dinámicos a propósito: la píldora es vidrio claro y se apoya
    // casi siempre sobre las hojas blancas del rediseño, así que un color
    // adaptativo como `.label` se volvería blanco —invisible— con el dispositivo
    // en modo oscuro. Es la misma razón por la que `activeTintColor` pide un
    // color concreto: evitar el auto-atenuado al presentar sheets.

    /// Tab seleccionada y tinte del FAB (#0D0D0F).
    static let daWalletTexto = UIColor(red: 0x0D / 255.0, green: 0x0D / 255.0, blue: 0x0F / 255.0, alpha: 1.0)
    /// Tabs sin seleccionar (#9A9AA4).
    static let daWalletTextoSuave = UIColor(red: 0x9A / 255.0, green: 0x9A / 255.0, blue: 0xA4 / 255.0, alpha: 1.0)
}
