import Foundation
import Testing
@testable import WorkoutBuddy

struct RecordRulesTests {
    private let bench = UUID()
    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func set(_ reps: Int, _ kg: Double) -> ExercisePerformance.DoneSet {
        .init(id: UUID(), reps: reps, kg: kg)
    }

    /// A performance `days` after `base`.
    private func perf(
        _ sets: [ExercisePerformance.DoneSet], day: Double = 0, exercise: UUID? = nil, session: UUID = UUID()
    ) -> ExercisePerformance {
        ExercisePerformance(
            exerciseID: exercise ?? bench, sessionID: session, startedAt: base.addingTimeInterval(day * 86_400),
            sets: sets)
    }

    // MARK: Numbers

    @Test func epleyValues() {
        #expect(RecordRules.epley(reps: 10, kg: 60) == 80)
        #expect(abs(RecordRules.epley(reps: 1, kg: 100) - 103.3333) < 0.001)
        #expect(RecordRules.epley(reps: 0, kg: 100) == 100)
    }

    @Test func roundingIsHalfToEven() {
        #expect(RecordRules.rounded(54.25) == 54.2)
        #expect(RecordRules.rounded(54.35) == 54.4)
        #expect(RecordRules.rounded(103.3333) == 103.3)
        #expect(RecordRules.rounded(0) == 0)
    }

    @Test func comparisonUsesRoundedValues() {
        // 52.45 x 1 rep = 54.198 and 52.48 x 1 = 54.229 both show as 54.2, so the later one is a tie.
        let a = perf([set(1, 52.45)], day: 0)
        let b = perf([set(1, 52.48)], day: 1)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: a) == 54.2)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: b) == 54.2)
        #expect(!RecordRules.newRecords(in: b, among: [a, b]).contains(.estimatedOneRepMax))
        // 52.51 x 1 = 54.262 shows as 54.3: a record.
        let c = perf([set(1, 52.51)], day: 1)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: c) == 54.3)
        #expect(RecordRules.newRecords(in: c, among: [a, c]).contains(.estimatedOneRepMax))
    }

    @Test func formattingTheRoundedValueShowsItExactly() {
        let us = Locale(identifier: "en_US")
        let cases: [(Double, String)] = [
            (RecordRules.epley(reps: 3, kg: 13.5), "14.8"),  // raw 14.850000000000001
            (RecordRules.epley(reps: 1, kg: 4.5), "4.6"),  // raw 4.65, formatter shows "4.7"
            (RecordRules.epley(reps: 1, kg: 16.5), "17"),  // raw 17.05, formatter shows "17.1"
            (RecordRules.epley(reps: 1, kg: 52.5), "54.3"),
        ]
        for (raw, text) in cases {
            let rounded = RecordRules.rounded(raw)
            #expect(Formatters.kg(rounded, locale: us) == text)
        }
    }

    @Test func estimatedOneRepMaxOnTheRealGrid() {
        #expect(RecordRules.value(of: .estimatedOneRepMax, for: set(1, 52.5)) == 54.3)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: perf([set(1, 52.5)])) == 54.3)
    }

    @Test func onGridValuesThatRoundTogetherAreATie() {
        // 15.5 kg x 1 = 16.0167 and 15 kg x 2 = 16.0 differ by less than 0.05 and both show 16.0.
        let a = perf([set(2, 15)], day: 0)
        let b = perf([set(1, 15.5)], day: 1)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: a) == 16.0)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: b) == 16.0)
        #expect(!RecordRules.newRecords(in: b, among: [a, b]).contains(.estimatedOneRepMax))
    }

    // MARK: Metrics

    @Test func metricsOfAPerformance() {
        let p = perf([set(10, 60), set(5, 80), set(1, 100)])
        #expect(RecordRules.value(of: .heaviestWeight, in: p) == 100)
        #expect(RecordRules.value(of: .estimatedOneRepMax, in: p) == 103.3)
        #expect(RecordRules.value(of: .bestSetVolume, in: p) == 600)
        #expect(RecordRules.value(of: .bestSessionVolume, in: p) == 1100)
    }

    @Test func setHoldingEachKind() {
        let a = set(10, 60), b = set(5, 80), c = set(1, 100)
        let p = perf([a, b, c])
        #expect(RecordRules.setID(holding: .heaviestWeight, in: p) == c.id)
        #expect(RecordRules.setID(holding: .estimatedOneRepMax, in: p) == c.id)
        #expect(RecordRules.setID(holding: .bestSetVolume, in: p) == a.id)
        #expect(RecordRules.setID(holding: .bestSessionVolume, in: p) == nil)
    }

    @Test func firstSetReachingTheBestHoldsIt() {
        let a = set(5, 70), b = set(5, 70)
        let p = perf([set(5, 60), a, b])
        #expect(RecordRules.setID(holding: .heaviestWeight, in: p) == a.id)
        #expect(RecordRules.setID(holding: .bestSetVolume, in: p) == a.id)
    }

    @Test func bodyweightAndZeroKgNeverCount() {
        let p = perf([set(15, 0), set(12, 0)])
        for kind in RecordKind.allCases { #expect(RecordRules.value(of: kind, in: p) == 0) }
        for kind in RecordKind.allCases { #expect(RecordRules.setID(holding: kind, in: p) == nil) }
        #expect(RecordRules.bests(of: [p]).isEmpty)
        let earlier = perf([set(10, 0)], day: 0)
        let later = perf([set(20, 0)], day: 1)
        #expect(RecordRules.newRecords(in: later, among: [earlier, later]).isEmpty)
    }

    // MARK: New records

    @Test func firstPerformanceIsTheBaseline() {
        let first = perf([set(5, 100)])
        #expect(RecordRules.newRecords(in: first, among: [first]).isEmpty)
        #expect(RecordRules.newRecords(in: first, among: []).isEmpty)
    }

    @Test func baselineAfterAZeroOnlySession() {
        // An earlier Bodyweight session has no value > 0, so the first weighted session is still the baseline.
        let bodyweight = perf([set(10, 0)], day: 0)
        let weighted = perf([set(5, 40)], day: 1)
        #expect(RecordRules.newRecords(in: weighted, among: [bodyweight, weighted]).isEmpty)
    }

    @Test func strictlyGreaterBeatsTieDoesNot() {
        let earlier = perf([set(5, 100)], day: 0)
        let tie = perf([set(5, 100)], day: 1)
        let better = perf([set(5, 102.5)], day: 2)
        #expect(RecordRules.newRecords(in: tie, among: [earlier, tie]).isEmpty)
        #expect(
            RecordRules.newRecords(in: better, among: [earlier, tie, better])
                == [.heaviestWeight, .estimatedOneRepMax, .bestSetVolume, .bestSessionVolume])
    }

    @Test func laterSessionBeatingOnlySomeKinds() {
        let earlier = perf([set(10, 60)], day: 0)  // 1RM 80, volume 600, weight 60
        // Heavier but fewer reps: weight 70, 1RM 70 * (1 + 5/30) = 81.7, set volume 350 (not beaten).
        let later = perf([set(5, 70)], day: 1)
        #expect(RecordRules.newRecords(in: later, among: [earlier, later]) == [.heaviestWeight, .estimatedOneRepMax])
    }

    @Test func sessionVolumeBeatenBySeveralSets() {
        let earlier = perf([set(10, 60)], day: 0)  // 600
        let later = perf([set(5, 60), set(5, 60), set(5, 60)], day: 1)  // 900, set volume 300
        #expect(RecordRules.newRecords(in: later, among: [earlier, later]) == [.bestSessionVolume])
    }

    @Test func onlyEarlierSessionsAreCompared() {
        let summarised = perf([set(5, 80)], day: 1)
        let earlier = perf([set(5, 70)], day: 0)
        let laterBetter = perf([set(5, 120)], day: 2)
        #expect(RecordRules.newRecords(in: summarised, among: [earlier, laterBetter]).contains(.heaviestWeight))
    }

    @Test func equalStartsUseTheIDTieBreak() {
        let low = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let high = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        let a = perf([set(5, 100)], session: low)
        let b = perf([set(5, 110)], session: high)
        #expect(RecordRules.isEarlier(a, than: b))
        #expect(!RecordRules.isEarlier(b, than: a))
        // The one sorting last is compared against the other, never the reverse.
        #expect(RecordRules.newRecords(in: b, among: [a, b]).contains(.heaviestWeight))
        #expect(RecordRules.newRecords(in: a, among: [a, b]).isEmpty)
    }

    @Test func otherExercisesAreIgnored() {
        let squat = UUID()
        let squatHeavy = perf([set(5, 200)], day: 0, exercise: squat)
        let first = perf([set(5, 50)], day: 1)
        // Bench has no earlier bench session, so it's a baseline, however heavy the squat was.
        #expect(RecordRules.newRecords(in: first, among: [squatHeavy, first]).isEmpty)
    }

    @Test func sameNameDifferentIDsAreKeptApart() {
        // Two exercises that share a name are different IDs; records never mix.
        let other = UUID()
        let a = perf([set(5, 100)], day: 0)
        let b = perf([set(5, 60)], day: 1, exercise: other)
        let c = perf([set(5, 70)], day: 2, exercise: other)
        #expect(RecordRules.newRecords(in: c, among: [a, b, c]).contains(.heaviestWeight))
        #expect(RecordRules.bests(of: [a])[.heaviestWeight]?.value == 100)
        #expect(RecordRules.bests(of: [b, c])[.heaviestWeight]?.value == 70)
    }

    // MARK: Bests

    @Test func recordDateIsTheFirstSessionReachingTheBest() {
        let first = perf([set(5, 100)], day: 0)
        let tie = perf([set(5, 100)], day: 3)
        let lower = perf([set(5, 90)], day: 5)
        let bests = RecordRules.bests(of: [lower, tie, first])
        #expect(bests[.heaviestWeight]?.date == first.startedAt)
        #expect(bests[.heaviestWeight]?.sessionID == first.sessionID)
        #expect(bests[.heaviestWeight]?.value == 100)
    }

    @Test func bestsMovesToALaterBetterSession() {
        let first = perf([set(5, 100)], day: 0)
        let better = perf([set(5, 105)], day: 4)
        let bests = RecordRules.bests(of: [better, first])
        #expect(bests[.heaviestWeight]?.date == better.startedAt)
        #expect(bests[.bestSessionVolume]?.value == 525)
    }

    // MARK: Badges

    @Test func badgesGoToTheFirstSetReachingTheBest() {
        let earlier = perf([set(5, 60)], day: 0)
        let a = set(5, 70), b = set(5, 70)
        let later = perf([set(5, 65), a, b], day: 1)
        let badges = RecordRules.badges(for: later.sessionID, in: [earlier, later])
        #expect(badges.setKinds[a.id] == [.heaviestWeight, .estimatedOneRepMax, .bestSetVolume])
        #expect(badges.setKinds[b.id] == nil)
        #expect(badges.sessionVolumeExerciseIDs == [bench])
    }

    @Test func firstSessionHasNoBadges() {
        let first = perf([set(5, 60)])
        #expect(RecordRules.badges(for: first.sessionID, in: [first]) == RecordBadges())
    }

    @Test func badgesStayOnAnOlderSessionAfterALaterBetterOne() {
        let first = perf([set(5, 60)], day: 0)
        let middleSet = set(5, 70)
        let middle = perf([middleSet], day: 1)
        let last = perf([set(5, 80)], day: 2)
        let all = [first, middle, last]
        #expect(RecordRules.badges(for: middle.sessionID, in: all).setKinds[middleSet.id]?.contains(.heaviestWeight) == true)
        #expect(RecordRules.badges(for: middle.sessionID, in: all) == RecordRules.badges(for: middle.sessionID, in: [first, middle]))
    }

    @Test func removingAnEarlierPerformanceMovesABadgeLater() {
        let a = perf([set(5, 100)], day: 0)
        let bSet = set(5, 90)
        let b = perf([bSet], day: 1)
        let cSet = set(5, 95)
        let c = perf([cSet], day: 2)
        // With a, neither b nor c beats 100.
        #expect(RecordRules.badges(for: c.sessionID, in: [a, b, c]).setKinds.isEmpty)
        // Delete a: b is the baseline, so c now beats it.
        let after = RecordRules.badges(for: c.sessionID, in: [b, c])
        #expect(after.setKinds[cSet.id]?.contains(.heaviestWeight) == true)
        #expect(RecordRules.badges(for: b.sessionID, in: [b, c]).setKinds.isEmpty)
    }

    @Test func badgesOfOtherSessionsAreNotIncluded() {
        let first = perf([set(5, 60)], day: 0)
        let second = perf([set(5, 70)], day: 1)
        #expect(RecordRules.badges(for: first.sessionID, in: [first, second]) == RecordBadges())
    }

    @Test func sessionVolumeBadgeWithoutSetBadges() {
        let earlier = perf([set(10, 60)], day: 0)
        let later = perf([set(5, 60), set(5, 60), set(5, 60)], day: 1)
        let badges = RecordRules.badges(for: later.sessionID, in: [earlier, later])
        #expect(badges.setKinds.isEmpty)
        #expect(badges.sessionVolumeExerciseIDs == [bench])
    }
}
