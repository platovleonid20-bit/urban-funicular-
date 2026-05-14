import Foundation
import CryptoKit

final class EncryptionService {
    static let shared = EncryptionService()
    private init() {}

    struct KeyPair {
        let publicKey: String
        let privateKey: String
    }

    func generateKeyPair() -> KeyPair {
        let privateKey = Curve25519.KeyAgreement.PrivateKey()
        let publicKeyData = privateKey.publicKey.rawRepresentation
        let privateKeyData = privateKey.rawRepresentation
        return KeyPair(
            publicKey: publicKeyData.base64EncodedString(),
            privateKey: privateKeyData.base64EncodedString()
        )
    }

    func encrypt(_ message: String) -> String {
        guard let data = message.data(using: .utf8) else { return "" }
        let key = SymmetricKey(size: .bits256)
        guard let sealedBox = try? AES.GCM.seal(data, using: key) else { return "" }
        return sealedBox.combined?.base64EncodedString() ?? ""
    }

    func decrypt(_ encrypted: String, key: SymmetricKey) -> String? {
        guard
            let data = Data(base64Encoded: encrypted),
            let sealedBox = try? AES.GCM.SealedBox(combined: data),
            let decrypted = try? AES.GCM.open(sealedBox, using: key),
            let text = String(data: decrypted, encoding: .utf8)
        else { return nil }
        return text
    }

    func hashPassword(_ password: String) -> String {
        let data = Data(password.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}
