//
//  ViewController.swift
//  ZWB_VapPlayer
//
//  Created by hule on 2026/6/15.
//

import UIKit
import QGVAPlayer
import ZWBVapPlayer

class ViewController: UIViewController, HWDMP4PlayDelegate {
    private let vapView = ZWBVapPlayerView()
    private let officialRawView = UIView()
    private let statusLabel = UILabel()
    private let playLocalButton = UIButton(type: .system)
    private let playRemoteButton = UIButton(type: .system)
    private let playOfficialRawButton = UIButton(type: .system)
    private let buttonStackView = UIStackView()
    private let remoteVideoURL = URL(string: "https://res.gimmelive.net/def/pic/1780563698921?imageslim")!
    private let demoMaterialAspectRatio = CGFloat(1334.0 / 750.0)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupSubviews()
        setupEvents()
    }

    private func setupSubviews() {
        vapView.translatesAutoresizingMaskIntoConstraints = false
        vapView.backgroundColor = UIColor(red: 1.0, green: 0.69, blue: 0.16, alpha: 1.0)
        vapView.layer.borderColor = UIColor.systemOrange.cgColor
        vapView.layer.borderWidth = 2

        officialRawView.translatesAutoresizingMaskIntoConstraints = false
        officialRawView.backgroundColor = UIColor(red: 1.0, green: 0.69, blue: 0.16, alpha: 1.0)
        officialRawView.layer.borderColor = UIColor.systemBlue.cgColor
        officialRawView.layer.borderWidth = 2
        officialRawView.isHidden = true

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "ZWBVapPlayer Demo"
        statusLabel.textAlignment = .center
        statusLabel.font = .preferredFont(forTextStyle: .headline)
        statusLabel.adjustsFontForContentSizeCategory = true

        playLocalButton.setTitle("Play Local Loop", for: .normal)
        playLocalButton.addTarget(self, action: #selector(playLocalDemo), for: .touchUpInside)

        playRemoteButton.setTitle("Play Remote Loop", for: .normal)
        playRemoteButton.addTarget(self, action: #selector(playRemoteDemo), for: .touchUpInside)

        playOfficialRawButton.setTitle("Official UIView Loop", for: .normal)
        playOfficialRawButton.addTarget(self, action: #selector(playOfficialRawDemo), for: .touchUpInside)

        buttonStackView.translatesAutoresizingMaskIntoConstraints = false
        buttonStackView.axis = .vertical
        buttonStackView.spacing = 12
        buttonStackView.alignment = .fill
        buttonStackView.addArrangedSubview(playLocalButton)
        buttonStackView.addArrangedSubview(playRemoteButton)
        buttonStackView.addArrangedSubview(playOfficialRawButton)

        view.addSubview(vapView)
        view.addSubview(officialRawView)
        view.addSubview(statusLabel)
        view.addSubview(buttonStackView)

        NSLayoutConstraint.activate([
            vapView.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            vapView.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            vapView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            vapView.heightAnchor.constraint(equalTo: vapView.widthAnchor, multiplier: demoMaterialAspectRatio),

            officialRawView.leadingAnchor.constraint(equalTo: vapView.leadingAnchor),
            officialRawView.trailingAnchor.constraint(equalTo: vapView.trailingAnchor),
            officialRawView.topAnchor.constraint(equalTo: vapView.topAnchor),
            officialRawView.bottomAnchor.constraint(equalTo: vapView.bottomAnchor),

            statusLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            statusLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            statusLabel.topAnchor.constraint(equalTo: vapView.bottomAnchor, constant: 24),

            buttonStackView.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            buttonStackView.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            buttonStackView.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 24)
        ])
    }

    private func setupEvents() {
        vapView.onEvent = { [weak self] event in
            switch event {
            case .started:
                self?.statusLabel.text = "Playing"
            case .restartedAfterVisible:
                self?.statusLabel.text = "Loop restarted after visible"
            case .finished:
                self?.statusLabel.text = "Finished"
            case .failed(let error):
                self?.statusLabel.text = "Failed: \(error.localizedDescription)"
            default:
                break
            }
        }
    }

    private func playRemoteExample(videoURL: URL, avatarURL: URL) {
        vapView.play(
            .remote(videoURL),
            options: .init(loopMode: .forever),
            replacements: [
                "sTxt1": .styledText("Swift VAP", color: .systemBlue),
                "savatar1": .imageURL(avatarURL)
            ]
        )
    }

    @objc private func playLocalDemo() {
        statusLabel.text = "Loading local material"
        showWrappedPlayer()
        vapView.play(
            .bundle(name: "video", bundle: .main, subdirectory: "VAPLocalDemo"),
            options: .init(loopMode: .forever, contentMode: .aspectFit),
            replacements: demoReplacements()
        )
    }

    @objc private func playRemoteDemo() {
        statusLabel.text = "Loading remote material"
        showWrappedPlayer()
        vapView.play(
            .remote(remoteVideoURL, cacheKey: "gimmelive_1780563698921"),
            options: .init(loopMode: .forever, contentMode: .aspectFit),
            replacements: demoReplacements()
        )
    }

    @objc private func playOfficialRawDemo() {
        guard !ZWBVapEnvironment.isSimulator else {
            showOfficialRawPlayer()
            officialRawView.stopHWDMP4()
            statusLabel.text = "Official UIView skipped on Simulator"
            return
        }
        guard let path = Bundle.main.path(forResource: "video", ofType: "mp4") else {
            statusLabel.text = "Official failed: video.mp4 not found"
            return
        }
        showOfficialRawPlayer()
        statusLabel.text = "Official UIView playing"
        officialRawView.hwd_enterBackgroundOP = .stop
        officialRawView.setMute(false)
        officialRawView.playHWDMP4(path, repeatCount: -1, delegate: self)
    }

    private func showWrappedPlayer() {
        officialRawView.stopHWDMP4()
        officialRawView.isHidden = true
        vapView.isHidden = false
    }

    private func showOfficialRawPlayer() {
        vapView.stop()
        vapView.isHidden = true
        officialRawView.isHidden = false
    }

    private func demoReplacements() -> [String: ZWBVapReplacement] {
        [
            "sTxt1": .styledText("ZWBVapPlayer", color: .systemPink),
            "savatar1": .image(makeDemoAvatar())
        ]
    }

    private func makeDemoAvatar() -> UIImage {
        let size = CGSize(width: 160, height: 160)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor.systemTeal.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))

            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 52),
                .foregroundColor: UIColor.white
            ]
            let text = "Z"
            let textSize = text.size(withAttributes: attributes)
            let rect = CGRect(
                x: (size.width - textSize.width) / 2,
                y: (size.height - textSize.height) / 2,
                width: textSize.width,
                height: textSize.height
            )
            text.draw(in: rect, withAttributes: attributes)
        }
    }

    func viewDidFailPlayMP4(_ error: Error!) {
        DispatchQueue.main.async { [weak self] in
            self?.statusLabel.text = "Official failed: \(error?.localizedDescription ?? "unknown")"
        }
    }

    func viewDidStartPlayMP4(_ container: UIView!) {
        DispatchQueue.main.async { [weak self] in
            self?.statusLabel.text = "Official UIView playing"
        }
    }

    func content(forVapTag tag: String!, resource info: QGVAPSourceInfo!) -> String! {
        switch tag {
        case "sTxt1":
            return "Official API"
        case "savatar1":
            return "savatar1"
        default:
            return tag
        }
    }

    func loadVapImage(withURL urlStr: String!, context: [AnyHashable: Any]!, completion completionBlock: @escaping VAPImageCompletionBlock) {
        completionBlock(makeDemoAvatar(), nil, urlStr)
    }
}
