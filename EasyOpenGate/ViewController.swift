//
//  ViewController.swift
//  EasyOpenGate
//
//  Created by Felipe Henrique Domingos on 15/12/25.
//

import UIKit

final class ViewController: UIViewController {

    private let statusLabel = UILabel()
    private let connectButton = UIButton(type: .system)
    private let pulseButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupUI()

        MQTTManager.shared.onStatusChange = { [weak self] status in
            DispatchQueue.main.async {
                self?.statusLabel.text = status
            }
        }
    }

    private func setupUI() {
        statusLabel.text = "Desconectado"
        statusLabel.textAlignment = .center

        connectButton.setTitle("Conectar", for: .normal)
        connectButton.addTarget(self, action: #selector(connectTapped), for: .touchUpInside)

        pulseButton.setTitle("PULSE", for: .normal)
        pulseButton.titleLabel?.font = .boldSystemFont(ofSize: 20)
        pulseButton.addTarget(self, action: #selector(pulseTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [statusLabel, connectButton, pulseButton])
        stack.axis = .vertical
        stack.spacing = 20

        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.widthAnchor.constraint(equalToConstant: 240)
        ])
    }

    @objc private func connectTapped() {
        MQTTManager.shared.connect()
    }

    @objc private func pulseTapped() {
        MQTTManager.shared.sendPulse()
    }
}
