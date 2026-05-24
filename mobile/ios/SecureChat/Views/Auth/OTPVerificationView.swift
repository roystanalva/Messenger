import SwiftUI

struct OTPVerificationView: View {
    let otpId: String
    let phoneHash: String

    @State private var otpCode = ""
    @State private var isLoading = false
    @State private var navigateToProfile = false
    @State private var token = ""
    @State private var userId = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("Enter the 6-digit code")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Sent to \(phoneHash.prefix(8))...")
                .font(.subheadline)
                .foregroundColor(.secondary)

            TextField("000000", text: $otpCode)
                .keyboardType(.numberPad)
                .font(.system(size: 32, design: .monospaced))
                .multilineTextAlignment(.center)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)

            Button(action: verifyOTP) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Text("Verify")
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(12)
            .disabled(isLoading || otpCode.count < 6)

            Spacer()
        }
        .padding(24)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func verifyOTP() {
        isLoading = true
        Task {
            do {
                let response = try await APIClient.shared.verifyOTP(
                    otpId: otpId,
                    otpCode: otpCode,
                    identityKey: ""
                )
                token = response.token
                userId = response.userId
                await APIClient.shared.setToken(response.token)
                navigateToProfile = true
            } catch {
                print("OTP verification failed: \(error)")
            }
            isLoading = false
        }
    }
}
