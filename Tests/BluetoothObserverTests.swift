import XCTest

/// 1.1 (2) crash: an IOBluetooth connect notification arrived on a
/// background thread right after wake and `MainActor.assumeIsolated` trapped.
final class BluetoothObserverTests: XCTestCase {
    func testNotificationFromBackgroundThreadRunsOnMain() {
        let delivered = expectation(description: "delivered on main")
        DispatchQueue.global(qos: .userInitiated).async {
            XCTAssertFalse(Thread.isMainThread)
            BluetoothObserver.onMain {
                XCTAssertTrue(Thread.isMainThread)
                delivered.fulfill()
            }
        }
        wait(for: [delivered], timeout: 2)
    }

    func testNotificationOnMainThreadRunsImmediately() {
        var ran = false
        BluetoothObserver.onMain { ran = true }
        XCTAssertTrue(ran)
    }
}
