import Foundation

/// `{"type":"error","error":{"type":…,"message":…}}`; campos desconhecidos são ignorados.
public struct APIErrorBody: Decodable, Equatable, Sendable {
    public struct Detail: Decodable, Equatable, Sendable {
        public var type: String?
        public var message: String?
    }
    public var error: Detail?
    public var message: String? { error?.message }
}
