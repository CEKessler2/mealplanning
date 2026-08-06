import SwiftUI

struct SignInView: View {
    var body: some View {
        ZStack {
            // Literal white rather than Color(.systemBackground) so it stays
            // white if the phone is in dark mode.
            Color.white
                .ignoresSafeArea()

            VStack {
                Spacer()

                Button {
                    // Deliberately does nothing yet.
                } label: {
                    Text("Sign in")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(.black, in: .rect(cornerRadius: 12))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }
}

#Preview {
    SignInView()
}
