#if canImport(ActivityKit) && canImport(WidgetKit)
import ActivityKit
import SwiftUI
import WidgetKit
#if canImport(AppIntents)
import AppIntents
#endif

@available(iOS 16.2, *)
struct WorkoutRecommendationPill: View {
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "sparkles")
                .font(.caption.bold())
                .accessibilityHidden(true)
            Text(text)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.capgoBlueInk))
    }
}

@available(iOS 16.2, *)
struct WorkoutTimerLabel: View {
    let timer: WorkoutActiveTimer
    let now: Date

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "timer")
                .font(.subheadline.bold())
                .accessibilityHidden(true)
            WorkoutCountdownText(timer: timer, now: now)
                .font(.system(.title3, design: .rounded).weight(.bold))
        }
        .foregroundStyle(Color.capgoMint)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Rest timer"))
    }
}

/// Live Activities are archived snapshots, so a `TimelineView` does not tick between activity updates.
/// `Text(timerInterval:)` is rendered live by the system, keeping the countdown accurate on the Lock Screen
/// and in the Dynamic Island. Digits stay tabular so the width does not jitter every second.
@available(iOS 16.2, *)
struct WorkoutCountdownText: View {
    let timer: WorkoutActiveTimer
    let now: Date

    var body: some View {
        let start = Date(timeIntervalSince1970: TimeInterval(timer.startedAtMs) / 1000)
        let end = Date(timeIntervalSince1970: TimeInterval(timer.endAtMs) / 1000)
        if end > start, end > now {
            Text(timerInterval: start...end, countsDown: true)
                .monospacedDigit()
                .lineLimit(1)
                .multilineTextAlignment(.trailing)
        } else {
            Text(timer.remainingText(now: now))
                .monospacedDigit()
                .lineLimit(1)
        }
    }
}

@available(iOS 16.2, *)
struct RestProgressBackground: View {
    let timer: WorkoutActiveTimer
    let now: Date

    var body: some View {
        GeometryReader { proxy in
            let progress = timer.progress(now: now)
            let remainingWidth = proxy.size.width * (1 - progress)

            HStack(spacing: 0) {
                Rectangle()
                    // Kept dim so white/mint text and the completion button stay legible on top of it.
                    .fill(Color.capgoMint.opacity(0.35))
                    .frame(width: remainingWidth)
                Spacer(minLength: 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }
}

@available(iOS 16.2, *)
struct WorkoutCompletionButton: View {
    let sessionId: String
    var size = CGSize(width: 76, height: 62)

    var body: some View {
        Group {
            #if canImport(AppIntents)
            if #available(iOS 17.0, *) {
                Button(intent: CompleteSetIntent(sessionId: sessionId)) {
                    buttonBody
                }
                .buttonStyle(.plain)
            } else {
                buttonBody
            }
            #else
            buttonBody
            #endif
        }
        .accessibilityLabel(Text("Complete set"))
    }

    private var buttonBody: some View {
        ZStack {
            RoundedRectangle(cornerRadius: min(18, size.height * 0.3), style: .continuous)
                .fill(Color.capgoMint)
            // A dark glyph keeps ~9.5:1 contrast on mint; white was ~1.8:1.
            Image(systemName: "checkmark")
                .font(.system(size: min(24, size.height * 0.45), weight: .bold))
                .foregroundStyle(Color.capgoMintInk)
                .accessibilityHidden(true)
        }
        .frame(width: size.width, height: size.height)
    }
}

@available(iOS 16.2, *)
struct MissingSessionView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Capgo Widget Kit")
                .font(.headline)
                .foregroundStyle(.white)
            Text("No shared workout session was found. Check the App Group and Info.plist setup.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.black)
        )
    }
}

@available(iOS 16.2, *)
struct WorkoutDynamicIslandLeadingView: View {
    let attributes: WorkoutActivityAttributes

    var body: some View {
        Image(systemName: "figure.strengthtraining.traditional")
            .foregroundStyle(Color.capgoMint)
            .accessibilityHidden(true)
    }
}

@available(iOS 16.2, *)
struct WorkoutDynamicIslandTrailingView: View {
    let attributes: WorkoutActivityAttributes
    let contentState: WorkoutActivityAttributes.ContentState

    private var session: WorkoutSession? {
        try? WorkoutActivityStore.make().loadEnvelope(sessionId: attributes.sessionId)?.session
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            if let timer = session?.activeTimer(now: timeline.date) {
                WorkoutCountdownText(timer: timer, now: timeline.date)
                    .foregroundStyle(Color.capgoMint)
                    .accessibilityLabel(Text("Rest timer"))
            } else if contentState.isComplete {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.capgoMint)
                    .accessibilityLabel(Text("Session complete"))
            }
        }
    }
}

@available(iOS 16.2, *)
struct WorkoutDynamicIslandCenterView: View {
    let attributes: WorkoutActivityAttributes

    var body: some View {
        Text(attributes.title)
            .font(.headline)
            .lineLimit(1)
    }
}

@available(iOS 16.2, *)
struct WorkoutDynamicIslandBottomView: View {
    let attributes: WorkoutActivityAttributes
    let contentState: WorkoutActivityAttributes.ContentState

    private var session: WorkoutSession? {
        try? WorkoutActivityStore.make().loadEnvelope(sessionId: attributes.sessionId)?.session
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(session?.currentSet?.title ?? "Session complete")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Spacer(minLength: 8)
            if !(session?.isComplete ?? contentState.isComplete) {
                WorkoutCompletionButton(sessionId: attributes.sessionId, size: CGSize(width: 54, height: 44))
            }
        }
    }
}

@available(iOS 16.2, *)
struct WorkoutCompactLeadingView: View {
    let contentState: WorkoutActivityAttributes.ContentState

    var body: some View {
        if let activeExerciseIndex = contentState.activeExerciseIndex, let activeSetIndex = contentState.activeSetIndex {
            Text("\(activeExerciseIndex + 1).\(activeSetIndex + 1)")
                .font(.caption2.monospacedDigit())
                .contentTransition(.numericText())
                .accessibilityLabel(Text("Exercise \(activeExerciseIndex + 1), set \(activeSetIndex + 1)"))
        } else {
            Image(systemName: "checkmark")
                .accessibilityLabel(Text("Session complete"))
        }
    }
}

@available(iOS 16.2, *)
struct WorkoutCompactTrailingView: View {
    let contentState: WorkoutActivityAttributes.ContentState

    var body: some View {
        if contentState.isComplete {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.capgoMint)
                .accessibilityLabel(Text("Session complete"))
        } else if let timerStartedAtMs = contentState.timerStartedAtMs, let timerDurationMs = contentState.timerDurationMs {
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                let timer = WorkoutActiveTimer(
                    source: WorkoutSetReference(
                        exerciseIndex: 0,
                        setIndex: 0,
                        set: WorkoutSet(title: ""),
                        exercise: WorkoutExercise(id: "placeholder", title: "", sets: [])
                    ),
                    startedAtMs: timerStartedAtMs,
                    durationMs: timerDurationMs
                )
                WorkoutCountdownText(timer: timer, now: timeline.date)
                    .font(.caption2)
                    .frame(maxWidth: 44)
                    .accessibilityLabel(Text("Rest timer"))
            }
        }
    }
}

@available(iOS 16.2, *)
struct WorkoutMinimalView: View {
    let contentState: WorkoutActivityAttributes.ContentState

    var body: some View {
        if contentState.isComplete {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.capgoMint)
                .accessibilityLabel(Text("Session complete"))
        } else {
            Image(systemName: "figure.strengthtraining.traditional")
                .foregroundStyle(Color.capgoMint)
                .accessibilityLabel(Text("Workout in progress"))
        }
    }
}

extension Color {
    static let capgoMint = Color(red: 0.0, green: 0.85, blue: 0.62)
    static let capgoBlue = Color(red: 0.33, green: 0.56, blue: 1.0)
    /// Dark ink for glyphs drawn on `capgoMint` (about 9.5:1 contrast).
    static let capgoMintInk = Color(red: 0.0, green: 0.12, blue: 0.08)
    /// Deeper brand blue that keeps white caption text above 4.5:1 contrast.
    static let capgoBlueInk = Color(red: 0.2, green: 0.4, blue: 0.95)
}
#endif
