import SwiftUI
import CryptoKit

struct PhoneLoginView: View {
    @State private var phoneNumber = ""
    @State private var isLoading = false
    @State private var navigateToOTP = false
    @State private var otpId = ""
    @State private var phoneHash = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "lock.shield.fill")
                .font(.system(size: 64))
                .foregroundColor(.blue)

            Text("SecureChat")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Enter your phone number to get started.")
                .font(.body)
                .foregroundColor(.secondary)

            HStack {
                Text("🇺🇸 +1")
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)

                TextField("Phone number", text: $phoneNumber)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }

            Button(action: requestOTP) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Text("Send Verification Code")
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(12)
            .disabled(isLoading || phoneNumber.isEmpty)

            NavigationLink(
                destination: OTPVerificationView(otpId: otpId, phoneHash: phoneHash),
                isActive: $navigateToOTP
            ) { EmptyView() }

            Spacer()
        }
        .padding(24)
    }

    private func requestOTP() {
        isLoading = true
        let salt = UUID().uuidString
        let hash = SHA256.hash(data: "\(salt)\(phoneNumber)".data(using: .utf8)!)
        phoneHash = "sha256$\(salt)$\(hash.map { String(format: "%02x", $0) }.joined())"

        Task {
            do {
                let response = try await APIClient.shared.requestOTP(phoneHash: phoneHash, region: "US")
                otpId = response.otpId
                navigateToOTP = true
            } catch {
                print("OTP request failed: \(error)")
            }
            isLoading = false
        }
    }
}
