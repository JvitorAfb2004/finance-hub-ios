//
//  OnboardingView.swift
//  FinanceGenius
//

import SwiftUI

struct OnboardingView: View {
    @Binding var userName: String
    @Binding var isPresented: Bool

    @State private var nameInput = ""
    @State private var showError = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "dollarsign.circle.fill")
                .font(.system(size: 72))
                .foregroundColor(.brandPrimary)

            Text("Bem-vindo ao FinanceGenius")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.textPrimary)

            Text("Seu assistente financeiro pessoal")
                .font(.subheadline)
                .foregroundColor(.textSecondary)

            Spacer()

            VStack(alignment: .leading, spacing: 6) {
                Text("Como podemos te chamar?")
                    .font(.headline)
                    .foregroundColor(.textPrimary)

                TextField("Seu nome", text: $nameInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.body)
                    .submitLabel(.done)
                    .onSubmit(continueAction)

                if showError {
                    Text("Por favor, digite seu nome")
                        .font(.caption)
                        .foregroundColor(.semanticDanger)
                }
            }
            .padding(.horizontal, 32)

            Button(action: continueAction) {
                Text("Começar")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.brandPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .background(Color.appBackground)
    }

    private func continueAction() {
        let trimmed = nameInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            showError = true
            return
        }
        userName = trimmed
        isPresented = false
    }
}

struct OnboardingView_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingView(userName: .constant(""), isPresented: .constant(true))
    }
}
