import XCTest
@testable import Habla

@MainActor
private final class StubBackend: SpeechBackend {
    var available = true
    var authorized = true
    var startError: Error?
    var transcript: String? = "hola amigo"

    private(set) var availabilityChecks: [Locale] = []
    private(set) var authorizationRequests = 0
    private(set) var captureStarts = 0
    private(set) var captureStops = 0

    func isRecognizerAvailable(locale: Locale) -> Bool {
        availabilityChecks.append(locale)
        return available
    }

    func requestAuthorization() async -> Bool {
        authorizationRequests += 1
        return authorized
    }

    func startCapture() throws {
        captureStarts += 1
        if let startError { throw startError }
    }

    func stopCapture() async -> String? {
        captureStops += 1
        return transcript
    }
}

private struct AudioError: Error {}

@MainActor
final class SpeechEngineTests: XCTestCase {
    private let spanish = Locale(identifier: "es-ES")

    func testHappyPathRecordsAndReturnsTheTranscript() async {
        let backend = StubBackend()
        let engine = SpeechEngine(backend: backend)

        await engine.startRecording(locale: spanish)
        XCTAssertTrue(engine.isRecording)
        XCTAssertNil(engine.startFailure)
        XCTAssertEqual(backend.availabilityChecks, [spanish])
        XCTAssertEqual(backend.captureStarts, 1)

        let text = await engine.stopRecording()
        XCTAssertEqual(text, "hola amigo")
        XCTAssertFalse(engine.isRecording)
        XCTAssertEqual(backend.captureStops, 1)
    }

    // MARK: - Permission denied

    func testPermissionDeniedDoesNotStartCapture() async {
        let backend = StubBackend()
        backend.authorized = false
        let engine = SpeechEngine(backend: backend)

        await engine.startRecording(locale: spanish)

        XCTAssertFalse(engine.isRecording)
        XCTAssertEqual(engine.startFailure, .permissionDenied)
        XCTAssertEqual(backend.authorizationRequests, 1)
        XCTAssertEqual(backend.captureStarts, 0, "the microphone must not be touched without permission")
    }

    func testStopAfterPermissionDeniedReturnsNilWithoutTearingDownAnything() async {
        let backend = StubBackend()
        backend.authorized = false
        let engine = SpeechEngine(backend: backend)
        await engine.startRecording(locale: spanish)

        let text = await engine.stopRecording()

        XCTAssertNil(text)
        XCTAssertEqual(backend.captureStops, 0)
        XCTAssertFalse(engine.isRecording)
    }

    func testGrantingPermissionLaterClearsTheFailure() async {
        let backend = StubBackend()
        backend.authorized = false
        let engine = SpeechEngine(backend: backend)
        await engine.startRecording(locale: spanish)
        XCTAssertEqual(engine.startFailure, .permissionDenied)

        backend.authorized = true
        await engine.startRecording(locale: spanish)
        XCTAssertNil(engine.startFailure)
        XCTAssertTrue(engine.isRecording)
    }

    // MARK: - Other failures

    func testUnavailableRecognizerNeverAsksForPermissionOrStarts() async {
        let backend = StubBackend()
        backend.available = false
        let engine = SpeechEngine(backend: backend)

        await engine.startRecording(locale: spanish)

        XCTAssertEqual(engine.startFailure, .recognizerUnavailable)
        XCTAssertFalse(engine.isRecording)
        XCTAssertEqual(backend.authorizationRequests, 0)
        XCTAssertEqual(backend.captureStarts, 0)
    }

    func testAudioEngineFailureIsReportedAndNotRecording() async {
        let backend = StubBackend()
        backend.startError = AudioError()
        let engine = SpeechEngine(backend: backend)

        await engine.startRecording(locale: spanish)

        XCTAssertEqual(engine.startFailure, .audioEngineFailed)
        XCTAssertFalse(engine.isRecording)
        let text = await engine.stopRecording()
        XCTAssertNil(text)
    }

    func testStopWithoutStartDoesNothing() async {
        let backend = StubBackend()
        let engine = SpeechEngine(backend: backend)
        let text = await engine.stopRecording()
        XCTAssertNil(text)
        XCTAssertEqual(backend.captureStops, 0)
    }

    func testSecondStopDoesNotStopTwice() async {
        let backend = StubBackend()
        let engine = SpeechEngine(backend: backend)
        await engine.startRecording(locale: spanish)
        _ = await engine.stopRecording()
        let second = await engine.stopRecording()
        XCTAssertNil(second)
        XCTAssertEqual(backend.captureStops, 1)
    }
}
