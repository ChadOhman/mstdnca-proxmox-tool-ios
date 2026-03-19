import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = AuthViewModel()
    @FocusState private var focusedField: Field?

    enum Field { case url, username, password }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Logo / header
                    VStack(spacing: 8) {
                        Image(systemName: "server.rack")
                            .font(.system(size: 56))
                            .foregroundStyle(.tint)
                        Text("Proxmox Tool")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Connect to your infrastructure")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)

                    // Form
                    VStack(spacing: 16) {
                        FormField(label: "Server URL", placeholder: "https://proxmox.example.com") {
                            TextField("", text: $viewModel.serverURL)
                                .keyboardType(.URL)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .focused($focusedField, equals: .url)
                                .submitLabel(.next)
                                .onSubmit { focusedField = .username }
                        }

                        FormField(label: "Username", placeholder: "admin") {
                            TextField("", text: $viewModel.username)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .focused($focusedField, equals: .username)
                                .submitLabel(.next)
                                .onSubmit { focusedField = .password }
                        }

                        FormField(label: "Password", placeholder: "••••••••") {
                            SecureField("", text: $viewModel.password)
                                .focused($focusedField, equals: .password)
                                .submitLabel(.go)
                                .onSubmit { Task { await viewModel.login() } }
                        }
                        
                        // Advanced Settings
                        VStack(alignment: .leading, spacing: 12) {
                            Divider()
                                .padding(.horizontal, -8)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Advanced Settings")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundStyle(.primary)
                                
                                Toggle(isOn: $viewModel.allowInvalidSSL) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Use HTTP instead of HTTPS")
                                            .font(.subheadline)
                                        Text("For servers without valid SSL certificates")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .toggleStyle(.switch)
                                
                                if viewModel.allowInvalidSSL {
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .foregroundStyle(.orange)
                                            .font(.caption)
                                        Text("Warning: This uses unencrypted HTTP connections and may expose your credentials and data to security risks.")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .padding(.top, 4)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(.orange.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                        .padding(.top, 8)
                    }

                    // Error
                    if let error = viewModel.errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(error)
                                .font(.callout)
                                .foregroundStyle(.red)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    // Sign in button
                    Button {
                        Task { await viewModel.login() }
                    } label: {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView().tint(.white)
                            }
                            Text(viewModel.isLoading ? "Signing in…" : "Sign In")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(viewModel.serverURL.isEmpty ||
                              viewModel.username.isEmpty  ||
                              viewModel.password.isEmpty  ||
                              viewModel.isLoading)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .navigationBarHidden(true)
        }
    }
}

// MARK: - FormField helper

private struct FormField<Content: View>: View {
    let label: String
    let placeholder: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
            content()
                .padding(12)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color(.separator), lineWidth: 0.5)
                )
        }
    }
}

#Preview {
    LoginView()
}
