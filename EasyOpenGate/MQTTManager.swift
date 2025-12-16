//
//  MQTTManager.swift
//  EasyOpenGate
//
//  Created by Felipe Henrique Domingos on 15/12/25.
//

import Foundation
import CocoaMQTT
import Security

final class MQTTManager: NSObject {

    static let shared = MQTTManager()

    private var mqtt: CocoaMQTT?

    // Dados do HiveMQ Cloud
    private let host = "8f8baae94bfd451abc921d66cb13d231.s1.eu.hivemq.cloud"
    private let port: UInt16 = 8883
    private let username = "hivemq.webclient.1765854351362"
    private let password = "2p%y8aoO4mH.*kK7FE>Q"
    private let topic = "felipe/portao/cmd"

    var onStatusChange: ((String) -> Void)?

    private func log(_ items: Any...) {
        let msg = items.map { String(describing: $0) }.joined(separator: " ")
        print("[MQTT]", msg)
    }

    func connect() {
        log("Preparing connect to", host, ":", port, "clientID random")
        // Para depuração de ACL, você pode usar um ID fixo:
        // let clientID = "ios-debug"
        let clientID = "ios-\(UUID().uuidString.prefix(6))"
        let mqtt = CocoaMQTT(clientID: clientID, host: host, port: port)

        // Aumenta verbosidade do CocoaMQTT
        mqtt.logLevel = .debug

        mqtt.username = username
        mqtt.password = password
        mqtt.keepAlive = 60
        mqtt.cleanSession = true
        mqtt.autoReconnect = true
        mqtt.autoReconnectTimeInterval = 2
        mqtt.enableSSL = true

        // TLS/SNI: use apenas o peer name; não force kCFStreamSSLValidatesCertificateChain
        var sslSettings: [String: NSObject] = [:]
        sslSettings[kCFStreamSSLPeerName as String] = host as NSString
        mqtt.sslSettings = sslSettings

        mqtt.delegate = self
        self.mqtt = mqtt

        onStatusChange?("Conectando...")
        log("Calling connect() …")
        let ok = mqtt.connect()
        log("connect() returned =", ok, "clientID =", clientID, "cleanSession =", mqtt.cleanSession)
    }

    func disconnect() {
        log("Manual disconnect requested")
        mqtt?.disconnect()
    }

    func sendPulse() {
        guard let mqtt else {
            log("sendPulse: mqtt instance nil")
            onStatusChange?("Não conectado")
            return
        }
        guard mqtt.connState == .connected else {
            log("sendPulse: connState =", mqtt.connState)
            onStatusChange?("Não conectado")
            return
        }

        let mid = mqtt.publish(topic, withString: "PULSE", qos: .qos1)
        log("Published PULSE to", topic, "msgId =", mid)
        onStatusChange?("PULSE enviado ✅")
    }
}

extension MQTTManager: CocoaMQTTDelegate {

    // Mudança de estado (opcional no protocolo, mas disponível via @objc optional)
    func mqtt(_ mqtt: CocoaMQTT, didStateChangeTo state: CocoaMQTTConnState) {
        log("State changed to:", state)
    }

    func mqtt(_ mqtt: CocoaMQTT, didConnectAck ack: CocoaMQTTConnAck) {
        log("didConnectAck:", ack.rawValue, "-", ack.description)
        onStatusChange?(ack == .accept ? "Conectado 🔐" : "Falha de autenticação")
        if ack != .accept {
            log("ConnAck not accept, disconnecting …")
            mqtt.disconnect()
        }
    }

    func mqttDidDisconnect(_ mqtt: CocoaMQTT, withError err: Error?) {
        log("Disconnected. error =", String(describing: err))
        onStatusChange?("Desconectado")
    }

    // TLS trust callback (apenas para LOG; não altera política)
    func mqtt(_ mqtt: CocoaMQTT, didReceive trust: SecTrust, completionHandler: @escaping (Bool) -> Void) {
        log("TLS trust callback received. Performing default system evaluation …")
        #if canImport(Security)
        if #available(iOS 13.0, *) {
            var error: CFError?
            let ok = SecTrustEvaluateWithError(trust, &error)
            log("SecTrustEvaluateWithError ->", ok, "error:", String(describing: error))
            completionHandler(ok)
        } else {
            var result = SecTrustResultType.invalid
            let status = SecTrustEvaluate(trust, &result)
            let ok = (status == errSecSuccess) &&
                     (result == .unspecified || result == .proceed)
            log("SecTrustEvaluate -> status:", status, "result:", result.rawValue, "ok:", ok)
            completionHandler(ok)
        }
        #else
        log("Security framework not available; rejecting trust")
        completionHandler(false)
        #endif
    }

    // Publicação/Recepção/Assinatura — logs úteis
    func mqtt(_ mqtt: CocoaMQTT, didPublishMessage message: CocoaMQTTMessage, id: UInt16) {
        log("didPublishMessage id:", id, "topic:", message.topic, "qos:", message.qos.rawValue)
    }

    func mqtt(_ mqtt: CocoaMQTT, didPublishAck id: UInt16) {
        log("didPublishAck id:", id)
    }

    func mqtt(_ mqtt: CocoaMQTT, didReceiveMessage message: CocoaMQTTMessage, id: UInt16) {
        let payload = message.string ?? "<binary>"
        log("didReceiveMessage id:", id, "topic:", message.topic, "payload:", payload)
    }

    func mqtt(_ mqtt: CocoaMQTT, didSubscribeTopics success: NSDictionary, failed: [String]) {
        log("didSubscribeTopics success:", success, "failed:", failed)
    }

    func mqtt(_ mqtt: CocoaMQTT, didUnsubscribeTopics topics: [String]) {
        log("didUnsubscribeTopics:", topics)
    }

    func mqttDidPing(_ mqtt: CocoaMQTT) {
        log("didPing")
    }

    func mqttDidReceivePong(_ mqtt: CocoaMQTT) {
        log("didReceivePong")
    }
}
