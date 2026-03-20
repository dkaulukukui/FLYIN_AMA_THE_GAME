import UIKit
import SpriteKit

final class GameViewController: UIViewController {
    private let skView = SKView(frame: .zero)
    private var hasPresentedInitialScene = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        AudioManager.shared.prepareAudioSession()

        skView.frame = view.bounds
        skView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        skView.backgroundColor = UIColor(red: 0.00, green: 0.48, blue: 0.82, alpha: 1.0)
        skView.ignoresSiblingOrder = true
        skView.showsFPS = false
        skView.showsNodeCount = false
        view.addSubview(skView)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        presentInitialSceneIfNeeded()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentInitialSceneIfNeeded(force: skView.scene == nil)
    }

    private func presentInitialSceneIfNeeded(force: Bool = false) {
        guard force || !hasPresentedInitialScene else { return }
        guard view.bounds.width > 0, view.bounds.height > 0 else { return }

        hasPresentedInitialScene = true
        let scene = MenuScene(size: skView.bounds.size)
        scene.scaleMode = .resizeFill
        skView.presentScene(scene)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            guard let self else { return }
            self.skView.scene?.size = size
        })
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
    }
    override var shouldAutorotate: Bool { true }
}
