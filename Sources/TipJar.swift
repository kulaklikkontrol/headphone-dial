import StoreKit
import SwiftUI

/// Optional tips (consumable in-app purchases). The section stays hidden until the products exist
/// in App Store Connect, so the app works the same without them.
@MainActor
final class TipJar: ObservableObject {
    static let shared = TipJar()

    static var productIDs: [String] {
        let base = Bundle.main.bundleIdentifier ?? "com.ruzgar.kulaklikkontrol"
        return ["small", "medium", "large"].map { "\(base).tip.\($0)" }
    }

    @Published private(set) var products: [Product] = []
    @Published var thanks = false
    @Published var purchasing: String?
    private var updates: Task<Void, Never>?

    func load() async {
        if updates == nil {
            updates = Task {
                for await result in Transaction.updates {
                    if case .verified(let t) = result { await t.finish() }
                }
            }
        }
        guard products.isEmpty else { return }
        do {
            products = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price }
        } catch {
            products = []
        }
    }

    func buy(_ product: Product) async {
        purchasing = product.id
        defer { purchasing = nil }
        do {
            if case .success(let result) = try await product.purchase(), case .verified(let t) = result {
                await t.finish()
                thanks = true
            }
        } catch {}
    }
}

struct TipJarSection: View {
    @StateObject private var jar = TipJar.shared

    var body: some View {
        Group {
            if !jar.products.isEmpty {
                Section {
                    Text("Uygulama ücretsiz ve reklamsız. Beğendiyseniz küçük bir bahşişle geliştirilmesine destek olabilirsiniz.")
                        .font(.callout).foregroundStyle(.secondary)
                    HStack {
                        ForEach(jar.products, id: \.id) { p in
                            Button {
                                Task { await jar.buy(p) }
                            } label: {
                                VStack(spacing: 2) {
                                    Text(verbatim: emoji(p.id)).font(.title2)
                                    Text(p.displayPrice).font(.callout.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.bordered)
                            .disabled(jar.purchasing != nil)
                        }
                    }
                    if jar.thanks {
                        Label("Çok teşekkürler! Desteğiniz için minnettarız.", systemImage: "heart.fill")
                            .foregroundStyle(.pink)
                    }
                } header: {
                    Text("Geliştiriciyi destekle")
                }
            }
        }
        .task { await jar.load() }
    }

    private func emoji(_ id: String) -> String {
        id.hasSuffix("small") ? "☕️" : (id.hasSuffix("medium") ? "🍰" : "🎧")
    }
}
