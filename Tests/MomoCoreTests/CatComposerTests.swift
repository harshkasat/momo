import Testing
@testable import MomoCore

struct CatComposerTests {
    @Test func everyMoodBuildsBothSizes() {
        let composer = CatComposer()
        for mood in Mood.allCases {
            let bar = composer.grid(.bar, mood: mood, tick: 0, live: true)
            #expect(bar.width == 28 && bar.height == 14)
            let scene = composer.grid(.scene, mood: mood, tick: 0, live: true)
            #expect(scene.width == 44 && scene.height == 28)
        }
    }

    @Test func angryMenuBarHammersEveryTick() {
        let composer = CatComposer()
        let a = composer.grid(.bar, mood: .angry, tick: 0, live: true)
        let b = composer.grid(.bar, mood: .angry, tick: 1, live: true)
        #expect(a != b)
    }

    @Test func reducedMotionHoldsStill() {
        let composer = CatComposer()
        for mood in Mood.allCases {
            let first = composer.grid(.bar, mood: mood, tick: 0, live: false)
            let later = composer.grid(.bar, mood: mood, tick: 7, live: false)
            #expect(first == later)
        }
    }
}
