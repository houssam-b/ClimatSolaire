import SwiftUI

struct CacheNotice: View {
    @State private var visible = true

    var body: some View {
        if visible {
            Label("Données NASA en cache", systemImage: "internaldrive")
                .font(.footnote)
                .task {
                    try? await Task.sleep(for: .milliseconds(1500))
                    if !Task.isCancelled { visible = false }
                }
        }
    }
}
