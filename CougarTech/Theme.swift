import SwiftUI

/// BYU brand palette (brand.byu.edu/colors).
enum BYU {
    static let navy = Color(hex: 0x002E5D)      // primary
    static let royal = Color(hex: 0x0047BA)     // secondary
    static let blue = Color(hex: 0x0072CE)      // marketing accent
    static let lightBlue = Color(hex: 0xBDD6E6) // marketing accent
    static let burgundy = Color(hex: 0x9E2A2B)  // marketing accent
    static let background = Color(hex: 0xF2F5F9)
    static let card = Color.white
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// White rounded card with a soft shadow.
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(BYU.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: BYU.navy.opacity(0.08), radius: 8, y: 3)
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }

    /// Navy navigation bar with white title, BYU style.
    func byuNavBar() -> some View {
        self
            .toolbarBackground(BYU.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

/// Circle with a Technician's initial.
struct TechAvatar: View {
    let name: String
    var size: CGFloat = 32
    var body: some View {
        Text(String(name.prefix(1)))
            .font(.system(size: size * 0.45, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(BYU.royal, in: Circle())
    }
}
