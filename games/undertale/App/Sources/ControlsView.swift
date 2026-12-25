import UIKit

/// GameMaker key codes that Undertale reads.
enum Key: Int, CaseIterable {
    case enter = 13, shift = 16, control = 17, escape = 27
    case left = 37, up = 38, right = 39, down = 40
    case c = 67, x = 88, z = 90
}

/// Touch controls: a joystick for the left thumb, and three buttons on the right.
///
/// A drag works anywhere on the left half of the screen. The ring stays in the
/// bar beside the picture, because a ring under the thumb hides the menus.
final class ControlsView: UIView {
    var onKey: ((Key, Bool) -> Void)?
    /// The width of the free bar on the left of the picture.
    var barWidth: CGFloat = 0 { didSet { setNeedsLayout() } }
    /// Runs at the start of each touch. Return true to ignore the touch.
    var onTouch: (() -> Bool)?

    private static let radius: CGFloat = 56
    private static let deadZone: CGFloat = 14
    private static let buttonSize: CGFloat = 60

    private struct Button {
        let key: Key
        let view: UILabel
        var touches: Set<UITouch> = []
    }

    private var buttons: [Button] = []
    private let ring = UIView()
    private let knob = UIView()
    private var stick: UITouch?
    private var center0 = CGPoint.zero
    private var directions: Set<Key> = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        for (key, title, name) in [(Key.z, "Z", "Confirm"), (.x, "X", "Cancel"), (.c, "C", "Menu")] {
            let label = UILabel()
            label.text = title
            label.textAlignment = .center
            label.font = .monospacedSystemFont(ofSize: 24, weight: .bold)
            label.textColor = .white.withAlphaComponent(0.8)
            label.backgroundColor = .black.withAlphaComponent(0.35)
            label.layer.borderColor = UIColor.white.withAlphaComponent(0.5).cgColor
            label.layer.borderWidth = 2
            label.layer.cornerRadius = Self.buttonSize / 2
            label.clipsToBounds = true
            label.isAccessibilityElement = true
            label.accessibilityLabel = name
            label.accessibilityTraits = .button
            addSubview(label)
            buttons.append(Button(key: key, view: label))
        }
        for (view, size, alpha) in [(ring, Self.radius * 2, 0.12), (knob, 48, 0.4)] {
            view.bounds.size = CGSize(width: size, height: size)
            view.layer.cornerRadius = size / 2
            view.backgroundColor = .white.withAlphaComponent(alpha)
            view.isUserInteractionEnabled = false
            addSubview(view)
        }
        ring.layer.borderWidth = 2
        ring.layer.borderColor = UIColor.white.withAlphaComponent(0.4).cgColor
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let size = Self.buttonSize
        let right = bounds.width - max(safeAreaInsets.right, 12)
        let bottom = bounds.height - max(safeAreaInsets.bottom, 20)
        // On an iPhone, the buttons fit in the bar beside the 4:3 picture.
        let centers = [CGPoint(x: right - size * 0.5, y: bottom - size * 1.3),
                       CGPoint(x: right - size * 1.25, y: bottom - size * 0.5),
                       CGPoint(x: right - size * 0.5, y: bottom - size * 2.5)]
        for (button, center) in zip(buttons, centers) {
            button.view.bounds.size = CGSize(width: size, height: size)
            button.view.center = center
        }
        if stick == nil { rest() }
    }

    /// Lifts every key. A press must never outlive its touch.
    func releaseAll() {
        endStick()
        for index in buttons.indices {
            for touch in buttons[index].touches { lift(touch, from: index) }
        }
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if onTouch?() == true { return }
        for touch in touches {
            let point = touch.location(in: self)
            if let index = nearestButton(to: point) {
                press(touch, on: index)
            } else if stick == nil, point.x < bounds.midX {
                stick = touch
                center0 = point
                drawStick(at: point)
                ring.alpha = 1
                knob.alpha = 1
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let point = touch.location(in: self)
            if touch == stick {
                moveStick(to: point)
            } else if let old = buttons.firstIndex(where: { $0.touches.contains(touch) }),
                      let new = nearestButton(to: point), new != old {
                // Lets the thumb slide from one button to another.
                lift(touch, from: old)
                press(touch, on: new)
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if touch == stick { endStick() }
            for index in buttons.indices where buttons[index].touches.contains(touch) { lift(touch, from: index) }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    // MARK: - Buttons

    private func nearestButton(to point: CGPoint) -> Int? {
        let distances = buttons.map { hypot($0.view.center.x - point.x, $0.view.center.y - point.y) }
        guard let best = distances.min(), best < Self.buttonSize * 0.8 else { return nil }
        return distances.firstIndex(of: best)
    }

    private func press(_ touch: UITouch, on index: Int) {
        buttons[index].touches.insert(touch)
        guard buttons[index].touches.count == 1 else { return }
        buttons[index].view.backgroundColor = .white.withAlphaComponent(0.45)
        onKey?(buttons[index].key, true)
    }

    private func lift(_ touch: UITouch, from index: Int) {
        buttons[index].touches.remove(touch)
        guard buttons[index].touches.isEmpty else { return }
        buttons[index].view.backgroundColor = .black.withAlphaComponent(0.35)
        onKey?(buttons[index].key, false)
    }

    // MARK: - Joystick

    private func moveStick(to point: CGPoint) {
        var x = point.x - center0.x, y = point.y - center0.y
        let distance = hypot(x, y)
        if distance > Self.radius {
            // The ring follows the thumb, so that a reversal is short.
            let excess = 1 - Self.radius / distance
            center0.x += x * excess
            center0.y += y * excess
            x *= 1 - excess
            y *= 1 - excess
        }
        drawStick(at: point)
        set(Self.directions(x: x, y: y, current: directions))
    }

    /// Gives eight directions. A held direction needs less movement than a new
    /// one, so that a thumb near a boundary does not flicker.
    static func directions(x: CGFloat, y: CGFloat, current: Set<Key>) -> Set<Key> {
        let distance = hypot(x, y)
        guard distance >= deadZone else { return [] }
        var result: Set<Key> = []
        for (key, part) in [(Key.left, -x), (.right, x), (.up, -y), (.down, y)] {
            if part / distance > (current.contains(key) ? 0.32 : 0.44) { result.insert(key) }
        }
        return result
    }

    private func set(_ new: Set<Key>) {
        for key in directions.subtracting(new) { onKey?(key, false) }
        for key in new.subtracting(directions) { onKey?(key, true) }
        directions = new
    }

    /// Draws the ring at the thumb's height, but beside the picture.
    private func drawStick(at point: CGPoint) {
        let margin = Self.radius + 8
        ring.center = CGPoint(x: min(center0.x, max(barWidth - margin, margin)),
                              y: min(max(center0.y, margin), bounds.height - margin))
        knob.center = CGPoint(x: ring.center.x + point.x - center0.x, y: ring.center.y + point.y - center0.y)
    }

    /// Shows a faint ring that marks where the thumb can rest.
    private func rest() {
        center0 = CGPoint(x: barWidth, y: bounds.height * 0.65)
        drawStick(at: center0)
        ring.alpha = 0.5
        knob.alpha = 0.5
    }

    private func endStick() {
        stick = nil
        rest()
        set([])
    }
}
