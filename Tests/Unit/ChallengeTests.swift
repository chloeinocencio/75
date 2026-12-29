import SwiftData
import XCTest
@testable import SeventyFive

@MainActor
final class ChallengeTests: XCTestCase {
    private var container: ModelContainer!

    override func setUp() async throws {
        container = try ModelContainer(
            for: Challenge.self, DailyEntry.self, ProgressPhoto.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    /// A challenge that is on `day` today, with `finished` days fully logged.
    private func challenge(_ mode: ChallengeMode, onDay day: Int, finished: [Int]) -> Challenge {
        let start = Calendar.current.date(byAdding: .day, value: 1 - day, to: .now)!
        let challenge = Challenge(mode: mode, startDate: start)
        container.mainContext.insert(challenge)
        challenge.advanceDayIfNeeded()
        for number in finished { log(number, in: challenge) }
        return challenge
    }

    private func log(_ day: Int, in challenge: Challenge) {
        let entry = DailyEntry(dayNumber: day, date: .now, attemptNumber: challenge.attemptNumber)
        container.mainContext.insert(entry)
        entry.challenge = challenge
        challenge.mode.tasks.forEach(entry.markComplete)
    }

    func testStrictAllowsYesterdayThenRequiresRestart() {
        XCTAssertFalse(challenge(.hard, onDay: 3, finished: [1]).needsHardReset)
        XCTAssertTrue(challenge(.hard, onDay: 4, finished: [1]).needsHardReset)
    }

    func testRestartKeepsEarlierDays() {
        let c = challenge(.hard, onDay: 4, finished: [1])
        c.restartFromDayOne()
        XCTAssertEqual(c.currentDayNumber, 1)
        XCTAssertEqual(c.attemptNumber, 2)
        XCTAssertEqual(c.days.count, 1)
        XCTAssertEqual(c.completedDayCount, 0)
    }

    func testSteadyFinishesAt68Days() {
        XCTAssertEqual(challenge(.medium, onDay: 80, finished: Array(1...68)).outcome, .completed)
        XCTAssertEqual(challenge(.medium, onDay: 80, finished: Array(1...67)).outcome, .fellShort)
    }

    func testFinishingYesterdayExtendsTheStreakFriendsSee() {
        let c = challenge(.soft, onDay: 4, finished: [1, 2])
        XCTAssertEqual(c.progressSnapshot.streak, 0)
        log(3, in: c)
        XCTAssertEqual(c.progressSnapshot.streak, 3)
        XCTAssertEqual(c.progressSnapshot.day, 4)
    }

    func testRestDayExcusesOnlyTheWorkout() {
        let c = challenge(.soft, onDay: 1, finished: [])
        let entry = DailyEntry(dayNumber: 1, date: .now, isPlannedRestDay: true)
        container.mainContext.insert(entry)
        entry.challenge = c
        XCTAssertEqual(entry.requiredTasks.count, c.mode.tasks.count - 1)
        XCTAssertFalse(entry.isFullyComplete)
    }

    func testOldTierNamesStillLoad() {
        XCTAssertEqual(ChallengeMode(stored: "75 Hard"), .hard)
        XCTAssertEqual(ChallengeMode(stored: "strict"), .hard)
        XCTAssertNil(ChallengeMode(stored: "nonsense"))
    }

    func testNameFilterDoesNotBlockRealNames() {
        for name in ["Yoshito", "Draper", "Chloe", "Ashita"] { XCTAssertTrue(Sanitize.isAllowedName(name), name) }
        for name in ["kys", "f u c k", "you slut"] { XCTAssertFalse(Sanitize.isAllowedName(name), name) }
    }

    func testInviteCodes() {
        let code = Sanitize.newInviteCode()
        XCTAssertEqual(Sanitize.normalizedCode(Sanitize.formatted(code: code).lowercased()), code)
        XCTAssertNil(Sanitize.normalizedCode("ABC"))
    }
}
