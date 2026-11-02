import UIKit
import ZWBVapPlayer

final class ZWBVapDemoViewController: UIViewController {
    private let vapView = ZWBVapPlayerView()
    private let demoMaterialAspectRatio = CGFloat(1334.0 / 750.0)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        vapView.translatesAutoresizingMaskIntoConstraints = false
        vapView.backgroundColor = UIColor(red: 1.0, green: 0.69, blue: 0.16, alpha: 1.0)
        vapView.layer.borderColor = UIColor.systemOrange.cgColor
        vapView.layer.borderWidth = 2
        view.addSubview(vapView)
        NSLayoutConstraint.activate([
            vapView.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            vapView.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            vapView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            vapView.heightAnchor.constraint(equalTo: vapView.widthAnchor, multiplier: demoMaterialAspectRatio)
        ])

        vapView.onEvent = { event in
            if case .failed(let error) = event {
                print("VAP failed: \(error)")
            }
        }
    }

    func playLocalDemo() {
        guard let avatar = UIImage(systemName: "person.crop.circle.fill") else { return }
        vapView.play(
            .bundle(name: "video", subdirectory: "VAPLocalDemo"),
            options: .init(loopMode: .once, contentMode: .aspectFit),
            replacements: [
                "sTxt1": .styledText("Local demo", color: .systemRed),
                "savatar1": .image(avatar)
            ]
        )
    }

    func playRemoteLoopDemo(videoURL: URL, avatarURL: URL) {
        vapView.play(
            .remote(videoURL),
            options: .init(loopMode: .forever, contentMode: .aspectFit),
            replacements: [
                "sTxt1": .styledText("Remote loop", color: .systemBlue),
                "savatar1": .imageURL(avatarURL)
            ]
        )
    }
}
