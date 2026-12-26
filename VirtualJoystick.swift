import Foundation
import SpriteKit
import UIKit

/// Joystick ảo 360° tông gỗ cổ & vàng đồng kiểu Stardew Valley cho di chuyển tự do 8 hướng trong 3D.
/// Chạm bất kỳ vùng nửa trái màn hình là bám ngay vào ngón tay, trả về vector chuẩn hóa `CGVector(dx, dy)`.
final class VirtualJoystick: SKNode {

    let baseRadius: CGFloat = 50
    let knobRadius: CGFloat = 21
    private let deadzone: CGFloat = 0.14
    private let fullSpeedThreshold: CGFloat = 0.58

    let restPosition: CGPoint
    private let clampBounds: CGRect

    private let baseRing: SKShapeNode
    private let knob: SKShapeNode
    private let dirIndicator: SKShapeNode

    private(set) weak var trackingTouch: UITouch?
    private(set) var directionVector: CGVector = .zero
    var onVectorChanged: ((CGVector) -> Void)?

    init(restPosition: CGPoint, clampBounds: CGRect) {
        self.restPosition = restPosition
        self.clampBounds = clampBounds

        let oakDark = UIColor(red: 0.28, green: 0.15, blue: 0.07, alpha: 0.55)
        let gold = UIColor(red: 0.98, green: 0.82, blue: 0.36, alpha: 1)

        baseRing = SKShapeNode(circleOfRadius: baseRadius)
        baseRing.fillColor = oakDark
        baseRing.strokeColor = gold.withAlphaComponent(0.82)
        baseRing.lineWidth = 2.6

        let innerGuide = SKShapeNode(circleOfRadius: baseRadius * 0.56)
        innerGuide.fillColor = .clear
        innerGuide.strokeColor = UIColor(red: 0.96, green: 0.88, blue: 0.68, alpha: 0.24)
        innerGuide.lineWidth = 1.2
        baseRing.addChild(innerGuide)

        // Vòng cung chỉ hướng xoay theo hướng kéo 360°
        let arcPath = CGMutablePath()
        arcPath.addArc(center: .zero, radius: baseRadius - 2, startAngle: -.pi * 0.24, endAngle: .pi * 0.24, clockwise: false)
        dirIndicator = SKShapeNode(path: arcPath)
        dirIndicator.strokeColor = gold
        dirIndicator.lineWidth = 4.5
        dirIndicator.lineCap = .round
        dirIndicator.alpha = 0
        baseRing.addChild(dirIndicator)

        knob = SKShapeNode(circleOfRadius: knobRadius)
        knob.fillColor = UIColor(red: 0.72, green: 0.20, blue: 0.14, alpha: 0.90)
        knob.strokeColor = gold
        knob.lineWidth = 2.4

        super.init()
        position = restPosition
        zPosition = 102
        alpha = 0.80

        addChild(baseRing)

        // 4 mũi tên nhỏ 4 hướng (Lên/Xuống/Trái/Phải)
        for angle in [CGFloat(0), .pi / 2, .pi, -.pi / 2] {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: baseRadius - 7, y: 0))
            p.addLine(to: CGPoint(x: baseRadius - 13, y: 4))
            p.addLine(to: CGPoint(x: baseRadius - 13, y: -4))
            p.closeSubpath()
            let tick = SKShapeNode(path: p)
            tick.fillColor = UIColor(red: 0.98, green: 0.90, blue: 0.70, alpha: 0.45)
            tick.strokeColor = .clear
            tick.zRotation = angle
            baseRing.addChild(tick)
        }

        let coreDot = SKShapeNode(circleOfRadius: 6)
        coreDot.fillColor = gold
        coreDot.strokeColor = .clear
        knob.addChild(coreDot)
        addChild(knob)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func begin(touch: UITouch, at pointInParent: CGPoint) {
        guard trackingTouch == nil else { return }
        trackingTouch = touch
        removeAllActions()
        knob.removeAllActions()
        alpha = 1.0

        let distFromRest = hypot(pointInParent.x - restPosition.x, pointInParent.y - restPosition.y)
        if distFromRest > baseRadius * 0.65 {
            let clampedX = min(max(pointInParent.x, clampBounds.minX), clampBounds.maxX)
            let clampedY = min(max(pointInParent.y, clampBounds.minY), clampBounds.maxY)
            position = CGPoint(x: clampedX, y: clampedY)
        } else {
            position = restPosition
        }
        updateKnob(to: pointInParent)
    }

    func move(touch: UITouch, to pointInParent: CGPoint) {
        guard touch === trackingTouch else { return }
        updateKnob(to: pointInParent)
    }

    func end(touch: UITouch) {
        guard touch === trackingTouch else { return }
        reset()
    }

    func reset() {
        trackingTouch = nil
        if directionVector.dx != 0 || directionVector.dy != 0 {
            directionVector = .zero
            onVectorChanged?(.zero)
        }
        dirIndicator.alpha = 0
        knob.run(.move(to: .zero, duration: 0.10))
        run(.group([
            .move(to: restPosition, duration: 0.14),
            .fadeAlpha(to: 0.78, duration: 0.14)
        ]))
    }

    private func updateKnob(to pointInParent: CGPoint) {
        let s = max(0.5, xScale)
        let dx = (pointInParent.x - position.x) / s
        let dy = (pointInParent.y - position.y) / s
        let dist = hypot(dx, dy)
        let maxTravel = baseRadius - 6

        let clampedX: CGFloat
        let clampedY: CGFloat
        if dist > maxTravel && dist > 0.001 {
            clampedX = dx / dist * maxTravel
            clampedY = dy / dist * maxTravel
        } else {
            clampedX = dx
            clampedY = dy
        }
        knob.position = CGPoint(x: clampedX, y: clampedY)

        let norm = min(1, dist / maxTravel)
        let vec: CGVector
        if norm <= deadzone || dist < 0.001 {
            vec = .zero
            dirIndicator.alpha = 0
        } else {
            // Chuẩn hóa lại mượt từ 0 tại rìa deadzone (theo chuẩn input-systems) để đi bộ chậm hay chạy nhanh đều cực chuẩn!
            let rescaled = min(1, (norm - deadzone) / max(0.01, fullSpeedThreshold - deadzone))
            let mag = min(1, pow(rescaled, 1.15))
            vec = CGVector(dx: (dx / dist) * mag, dy: (dy / dist) * mag)
            dirIndicator.zRotation = atan2(dy, dx)
            dirIndicator.alpha = min(1, norm * 1.4)
        }

        if abs(vec.dx - directionVector.dx) > 0.01 || abs(vec.dy - directionVector.dy) > 0.01 {
            directionVector = vec
            onVectorChanged?(vec)
        }
    }
}
