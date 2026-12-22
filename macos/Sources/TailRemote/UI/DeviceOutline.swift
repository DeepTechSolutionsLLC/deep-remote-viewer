import SwiftUI

struct DeviceOutline: Shape {
    let laptop: Bool
    let compactDesktop: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func line(_ points: [(CGFloat, CGFloat)]) {
            for (index, pair) in points.enumerated() {
                let point = CGPoint(x: pair.0, y: pair.1)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
        if compactDesktop {
            path.move(to: CGPoint(x: 9, y: 47))
            path.addQuadCurve(to: CGPoint(x: 16, y: 39), control: CGPoint(x: 9, y: 42))
            line([(16, 39), (57, 22), (63, 22), (104, 39)])
            path.addQuadCurve(to: CGPoint(x: 104, y: 53), control: CGPoint(x: 119, y: 46))
            line([(104, 53), (64, 70), (56, 70), (16, 53)])
            path.addQuadCurve(to: CGPoint(x: 9, y: 47), control: CGPoint(x: 9, y: 50))
            line([(9, 47), (9, 62), (11, 66), (56, 85), (64, 85), (109, 66), (111, 62), (111, 46)])
            line([(60, 70), (60, 85)])
            line([(18, 62), (23, 64)])
            line([(28, 66), (33, 68)])
            path.addEllipse(in: CGRect(x: 98, y: 62, width: 2, height: 2))
        } else {
            path.addRoundedRect(
                in: CGRect(x: 10, y: 9, width: 100, height: 66), cornerSize: CGSize(width: 5, height: 5))
            path.addRect(CGRect(x: 15, y: 14, width: 90, height: 55))
            line([(21, 62), (42, 42), (51, 51), (70, 27), (99, 62)])
            line([(70, 27), (73, 39), (78, 37)])
            path.addEllipse(in: CGRect(x: 30, y: 24, width: 11, height: 11))
            if laptop {
                line([(11, 73), (2, 84), (4, 88), (116, 88), (118, 84), (109, 73)])
                line([(2, 84), (118, 84)])
                line([(51, 84), (53, 81), (67, 81), (69, 84)])
            } else {
                line([(52, 75), (49, 88), (71, 88), (68, 75)])
                line([(42, 88), (78, 88)])
            }
        }
        return path.applying(CGAffineTransform(scaleX: rect.width / 120, y: rect.height / 96))
    }
}
