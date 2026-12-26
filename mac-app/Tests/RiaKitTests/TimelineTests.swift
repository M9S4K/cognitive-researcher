import Testing
@testable import RiaKit

struct TimelineTests {
    @Test func clockLeavesPausesOut() {
        var clock = SessionClock()
        #expect(clock.elapsed(at: 50) == 0)
        clock.resume(at: 100)
        #expect(clock.elapsed(at: 110) == 10)
        clock.pause(at: 110)
        #expect(clock.elapsed(at: 500) == 10)
        clock.resume(at: 500)
        #expect(clock.elapsed(at: 505) == 15)
    }

    @Test func clockNeverRunsBackwards() {
        var clock = SessionClock()
        clock.resume(at: 100)
        #expect(clock.elapsed(at: 99.9) == 0)
    }

    @Test(arguments: [
        (2.0, 32_000, TimelineAligner.Placement()),               // exactly on time
        (2.05, 32_000, TimelineAligner.Placement()),              // ordinary jitter
        (3.0, 32_000, TimelineAligner.Placement(silence: 16_000)), // a second went missing
        (1.8, 32_000, TimelineAligner.Placement(drop: 1_600)),    // running ahead, buffer all surplus
    ])
    func placesBuffers(elapsed: Double, written: Int, expected: TimelineAligner.Placement) {
        let aligner = TimelineAligner(sampleRate: 16_000)
        #expect(aligner.place(frames: 1_600, startingAt: elapsed, written: written) == expected)
    }
}
