import AppKit
import GrabberKit

final class OrbSpinnerView: NSView {
    private let gradientLayer = CAGradientLayer()
    private var rotationAnimation: CABasicAnimation?
    private var isAnimating = false
    private let spinnerSize: CGFloat = 14

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.masksToBounds = true

        gradientLayer.type = .conic
        gradientLayer.colors = MotifView.stops.map { NSColor.palette($0).cgColor }
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 0.5)
        gradientLayer.frame = CGRect(x: 0, y: 0, width: spinnerSize, height: spinnerSize)
        layer?.addSublayer(gradientLayer)

        let maskLayer = CAShapeLayer()
        maskLayer.path = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: spinnerSize, height: spinnerSize), transform: nil)
        gradientLayer.mask = maskLayer

        checkReducedMotion()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(checkReducedMotion),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil
        )
    }

    @objc func checkReducedMotion() {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if reduceMotion || RunMode.isScreenshotTour {
            stopAnimating()
        } else if !isAnimating {
            startAnimating()
        }
    }

    private func startAnimating() {
        guard rotationAnimation == nil else { return }
        let animation = CABasicAnimation(keyPath: "transform.rotation.z")
        animation.fromValue = 0
        animation.toValue = 2 * Double.pi
        animation.duration = 2.0
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        gradientLayer.add(animation, forKey: "rotation")
        rotationAnimation = animation
        isAnimating = true
    }

    private func stopAnimating() {
        gradientLayer.removeAnimation(forKey: "rotation")
        rotationAnimation = nil
        isAnimating = false
    }

    override func layout() {
        super.layout()
        gradientLayer.frame = CGRect(x: 0, y: 0, width: spinnerSize, height: spinnerSize)
        if let maskLayer = gradientLayer.mask as? CAShapeLayer {
            maskLayer.path = CGPath(ellipseIn: gradientLayer.frame, transform: nil)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
