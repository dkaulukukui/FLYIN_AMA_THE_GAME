import UIKit
import SpriteKit

final class GameViewController: UIViewController {
    private let skView = SKView(frame: .zero)
    private var hasPresentedInitialScene = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        skView.frame = view.bounds
        skView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        skView.ignoresSiblingOrder = true
        skView.showsFPS = false
        skView.showsNodeCount = false
        view.addSubview(skView)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        guard !hasPresentedInitialScene else { return }
        guard view.bounds.width > 0, view.bounds.height > 0 else { return }

        hasPresentedInitialScene = true
        let scene = MenuScene(size: view.bounds.size)
        scene.scaleMode = .aspectFill
        skView.presentScene(scene)
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var shouldAutorotate: Bool { false }
}
