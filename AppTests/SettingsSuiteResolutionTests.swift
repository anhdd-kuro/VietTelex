import XCTest
@testable import VietTelex

final class SettingsSuiteResolutionTests: XCTestCase {
    func testTestSuiteTakesPrecedenceForEitherBundle() {
        XCTAssertEqual(
            AppState.resolveSettingsSuiteName(
                isTestHost: true,
                bundleIdentifier: AppState.developmentBundleIdentifier
            ),
            AppState.testSettingsSuiteName
        )
        XCTAssertEqual(
            AppState.resolveSettingsSuiteName(
                isTestHost: true,
                bundleIdentifier: AppState.stableBundleIdentifier
            ),
            AppState.testSettingsSuiteName
        )
    }

    func testDevelopmentBundleUsesItsOwnSuite() {
        XCTAssertEqual(
            AppState.resolveSettingsSuiteName(
                isTestHost: false,
                bundleIdentifier: AppState.developmentBundleIdentifier
            ),
            AppState.developmentSettingsSuiteName
        )
    }

    func testStableAndUnknownBundlesKeepTheProductionSuite() {
        XCTAssertEqual(
            AppState.resolveSettingsSuiteName(
                isTestHost: false,
                bundleIdentifier: AppState.stableBundleIdentifier
            ),
            AppState.stableSettingsSuiteName
        )
        XCTAssertEqual(
            AppState.resolveSettingsSuiteName(isTestHost: false, bundleIdentifier: nil),
            AppState.stableSettingsSuiteName
        )
    }

    func testSelfUpdaterOnlyTargetsTheStableBundle() {
        XCTAssertTrue(SelfUpdater.canInstallUpdate(bundleIdentifier: AppState.stableBundleIdentifier, homebrewCask: nil))
        XCTAssertFalse(SelfUpdater.canInstallUpdate(bundleIdentifier: AppState.developmentBundleIdentifier, homebrewCask: nil))
        XCTAssertFalse(SelfUpdater.canInstallUpdate(bundleIdentifier: nil, homebrewCask: nil))
    }

    /// Bản fork phát hành qua Homebrew: không kiểm tra, không báo, không cài bản của repo gốc —
    /// kể cả khi đã bật tự kiểm tra hoặc còn `pendingUpdateVersion` do bản cũ lưu lại.
    func testHomebrewBuildNeverUsesUpstreamUpdater() throws {
        let cask = "anhdd-kuro/tap/viettelex-kuro"
        XCTAssertFalse(SelfUpdater.canInstallUpdate(bundleIdentifier: AppState.stableBundleIdentifier, homebrewCask: cask))
        XCTAssertNil(UpdateCheck.outstandingUpdate(pending: "99.0", current: "2.0.4", homebrewCask: cask))
        XCTAssertEqual(UpdateCheck.outstandingUpdate(pending: "99.0", current: "2.0.4", homebrewCask: nil), "99.0")

        let s = AppState.shared
        let saved = (s.autoUpdateCheck, s.lastAutoUpdateCheckAt, s.lastAutoUpdateAttemptAt)
        defer { (s.autoUpdateCheck, s.lastAutoUpdateCheckAt, s.lastAutoUpdateAttemptAt) = saved }
        (s.autoUpdateCheck, s.lastAutoUpdateCheckAt, s.lastAutoUpdateAttemptAt) = (true, 0, 0)
        UpdateCheck.maybeAutoCheck(bundleIdentifier: AppState.stableBundleIdentifier, homebrewCask: cask)
        XCTAssertEqual(s.lastAutoUpdateAttemptAt, 0, "không được bắt đầu một lượt kiểm tra")

        XCTAssertNil(AppState.homebrewCask(info: [:]))
        XCTAssertNil(AppState.homebrewCask(info: ["VTHomebrewCask": ""]))
        // Info.plist của bản Release phải mang khoá này, đúng tên cask trong lệnh ở Cài đặt.
        let plist = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("App/Resources/Info.plist")
        XCTAssertEqual(AppState.homebrewCask(info: NSDictionary(contentsOf: plist) as? [String: Any]), cask)
        XCTAssertEqual(HomebrewUpdateSection.command(cask: cask), "brew upgrade --cask " + cask)
    }
}
