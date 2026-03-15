import Foundation

protocol InputProvider: AnyObject {
    var onStroke: ((StrokeInput) -> Void)? { get set }
    func setEnabled(_ enabled: Bool)
    func update(currentTime: TimeInterval)
}
