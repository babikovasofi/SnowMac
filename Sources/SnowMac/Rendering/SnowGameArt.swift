import SwiftUI

struct SnowBodyArt: View {
    let kind: SnowBodyKind

    private var frost: LinearGradient {
        LinearGradient(colors: [.white, Color(red: 0.69, green: 0.83, blue: 0.93)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            switch kind {
            case .ball:
                Circle().fill(frost).padding(1)
                    .overlay(alignment: .topLeading) {
                        Circle().fill(.white.opacity(0.75))
                            .frame(width: size.width * 0.22)
                            .offset(x: size.width * 0.22, y: size.height * 0.18)
                    }
            case .brick:
                RoundedRectangle(cornerRadius: 4).fill(frost).padding(1)
                    .overlay {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(.white.opacity(0.7), lineWidth: 1)
                            .padding(3)
                    }
            case .snowman:
                snowman
            }
        }
        .accessibilityHidden(true)
    }

    private var snowman: some View {
        Canvas { canvas, bounds in
            var ctx = canvas
            ctx.scaleBy(x: bounds.width / 42, y: bounds.height / 82)
            var branches = Path()
            for side: CGFloat in [-1, 1] {
                func twig(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                    CGPoint(x: 21 + side * x, y: y)
                }
                branches.move(to: twig(9, 42))
                branches.addLine(to: twig(15, 38))
                branches.addLine(to: twig(20, 31))
                branches.move(to: twig(17, 35))
                branches.addLine(to: twig(20, 35))
            }
            ctx.stroke(branches, with: .color(Color(red: 0.31, green: 0.20, blue: 0.15)),
                       style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            for (y, radius): (CGFloat, CGFloat) in [(65, 17), (38, 14), (16, 11)] {
                let rect = CGRect(x: 21 - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
                ctx.fill(Path(ellipseIn: rect), with: .radialGradient(
                    Gradient(colors: [.white, Color(red: 0.90, green: 0.95, blue: 0.99),
                                      Color(red: 0.66, green: 0.79, blue: 0.88)]),
                    center: CGPoint(x: 21 - radius * 0.32, y: y - radius * 0.38),
                    startRadius: 0, endRadius: radius * 1.5))
            }
            let scarf = Color(red: 0.65, green: 0.12, blue: 0.18)
            for rect in [CGRect(x: 13, y: 24, width: 16, height: 3),
                         CGRect(x: 25, y: 25, width: 3, height: 8)] {
                ctx.fill(Path(roundedRect: rect, cornerRadius: 1.3), with: .color(scarf))
            }
            for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(18, 14, 1), (24, 14, 1),
                    (19, 21, 0.65), (21, 21.5, 0.65), (23, 21, 0.65),
                    (21, 34, 1.35), (21, 40, 1.35), (21, 46, 1.35)] {
                ctx.fill(Path(ellipseIn: CGRect(x: x-r, y: y-r, width: 2*r, height: 2*r)),
                         with: .color(Color(white: 0.16)))
            }
            var carrot = Path()
            carrot.move(to: CGPoint(x: 20, y: 16))
            carrot.addLine(to: CGPoint(x: 27, y: 18))
            carrot.addLine(to: CGPoint(x: 20, y: 19))
            carrot.closeSubpath()
            ctx.fill(carrot, with: .color(.orange))
        }
    }
}

func drawSnowplow(in canvas: GraphicsContext, at center: CGPoint, snowLoad: CGFloat) {
    var context = canvas
    context.translateBy(x: center.x, y: center.y)
    context.scaleBy(x: -SnowGame.plowScale, y: SnowGame.plowScale)
    let left: CGFloat = -28
    let top: CGFloat = -13
    let pileHeight = min(1, max(0, snowLoad)) * 29
    if pileHeight > 1 {
        let bladeTip: CGFloat = 29
        let ground: CGFloat = 17
        var mound = Path()
        mound.move(to: CGPoint(x: bladeTip - 4, y: ground))
        mound.addQuadCurve(to: CGPoint(x: bladeTip + 5 + pileHeight, y: ground),
                           control: CGPoint(x: bladeTip + 1, y: ground - pileHeight * 1.8))
        mound.closeSubpath()
        context.fill(mound, with: .color(Color(red: 0.90, green: 0.96, blue: 1)))
    }
    var chassis = Path(roundedRect: CGRect(x: left, y: top + 10, width: 48, height: 17),
                       cornerRadius: 5)
    chassis.addRoundedRect(in: CGRect(x: left + 8, y: top, width: 23, height: 19),
                           cornerSize: CGSize(width: 5, height: 5))
    context.fill(chassis, with: .linearGradient(
        Gradient(colors: [Color(red: 0.31, green: 0.67, blue: 0.81), Color(red: 0.10, green: 0.28, blue: 0.43)]),
        startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: top + 27)
    ))
    let bumper = Path(roundedRect: CGRect(x: left + 1, y: top + 20, width: 47, height: 4), cornerRadius: 2)
    context.fill(bumper, with: .color(Color(red: 0.12, green: 0.21, blue: 0.29)))
    let window = Path(roundedRect: CGRect(x: left + 13, y: top + 3, width: 13, height: 10),
                      cornerRadius: 2)
    context.fill(window, with: .color(Color(red: 0.82, green: 0.94, blue: 0.98)))
    for row in 0..<3 {
        let vent = Path(roundedRect: CGRect(x: left + 31, y: top + 14 + CGFloat(row) * 2,
                                            width: 9, height: 1), cornerRadius: 0.5)
        context.fill(vent, with: .color(.black.opacity(0.45)))
    }
    let beacon = Path(roundedRect: CGRect(x: left + 17, y: top - 3, width: 7, height: 4),
                      cornerRadius: 2)
    context.fill(beacon, with: .color(.orange))
    let headlight = Path(ellipseIn: CGRect(x: left + 34, y: top + 9, width: 6, height: 6))
    context.fill(headlight, with: .color(Color(red: 1, green: 0.9, blue: 0.56)))
    for offset in [9.0, 35.0] {
        let wheel = Path(ellipseIn: CGRect(x: left + offset, y: top + 20, width: 11, height: 11))
        let hub = Path(ellipseIn: CGRect(x: left + offset + 3, y: top + 23, width: 5, height: 5))
        context.fill(wheel, with: .color(Color(red: 0.14, green: 0.21, blue: 0.27)))
        context.stroke(wheel, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 0.7, dash: [1, 1]))
        context.fill(hub, with: .color(.white.opacity(0.75)))
    }
    var blade = Path()
    blade.move(to: CGPoint(x: left + 42, y: top + 25))
    blade.addLine(to: CGPoint(x: left + 61, y: top + 15))
    blade.addQuadCurve(to: CGPoint(x: left + 60, y: top + 30),
                      control: CGPoint(x: left + 56, y: top + 24))
    blade.addLine(to: CGPoint(x: left + 44, y: top + 30))
    blade.closeSubpath()
    context.fill(blade, with: .linearGradient(
        Gradient(colors: [Color(red: 1, green: 0.79, blue: 0.29), Color(red: 0.68, green: 0.35, blue: 0.10)]),
        startPoint: CGPoint(x: 0, y: top + 15), endPoint: CGPoint(x: 0, y: top + 30)
    ))
    var bladeEdge = Path()
    bladeEdge.move(to: CGPoint(x: left + 44, y: top + 29))
    bladeEdge.addLine(to: CGPoint(x: left + 60, y: top + 29))
    context.stroke(bladeEdge, with: .color(.white.opacity(0.68)), lineWidth: 1)
}
