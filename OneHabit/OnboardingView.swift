import SwiftUI

struct OnboardingView: View {
    @AppStorage(Keys.onboardingDone) private var onboardingDone = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image("LaunchLogo").resizable().scaledToFit().frame(width: 84, height: 84)
                    .padding(12).background(Color.accentColor, in: RoundedRectangle(cornerRadius: 22))
                    .accessibilityHidden(true)
                Text("Never 2X. Grace, not shame.").font(.largeTitle.bold())
                Text("Pick one small habit. Show up most days. If you miss, you don't start over. You just don't miss twice.")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 12) {
                    Label("Everything stays on this iPhone. No account, no ads, no tracking.", systemImage: "lock")
                    Label("A two-minute version always counts.", systemImage: "timer")
                    Label("Not a medical, therapy, or crisis service. Help is one tap away.", systemImage: "heart.text.square")
                }
                .font(.subheadline)
                Button { onboardingDone = true } label: {
                    Text("Get started").font(.headline).frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
            }
            .padding(24)
        }
    }
}
