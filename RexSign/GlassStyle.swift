import SwiftUI

struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 22
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.55), Color.white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 10)
            }
    }
}

struct AnimatedGlassBackground: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red:0.06,green:0.08,blue:0.16), Color(red:0.10,green:0.10,blue:0.24), Color(red:0.06,green:0.08,blue:0.16)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color(red:0.45,green:0.56,blue:1.0).opacity(0.35))
                .frame(width: 300, height: 300)
                .blur(radius: 40)
                .offset(x: animate ? -80 : -140, y: animate ? -180 : -240)
                .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: animate)

            Circle()
                .fill(Color(red:0.65,green:0.45,blue:1.0).opacity(0.28))
                .frame(width: 260, height: 260)
                .blur(radius: 30)
                .offset(x: animate ? 150 : 110, y: animate ? 220 : 300)
                .animation(.easeInOut(duration: 7).repeatForever(autoreverses: true), value: animate)

            Circle()
                .fill(Color(red:0.30,green:0.80,blue:1.0).opacity(0.18))
                .frame(width: 220, height: 220)
                .blur(radius: 30)
                .offset(x: animate ? 120 : 60, y: animate ? -120 : -60)
                .animation(.easeInOut(duration: 5).repeatForever(autoreverses: true), value: animate)
        }
        .ignoresSafeArea()
        .onAppear { animate = true }
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }

    func rexBackground() -> some View {
        self.background(AnimatedGlassBackground())
    }
}
