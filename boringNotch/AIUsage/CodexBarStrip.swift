//
//  CodexBarStrip.swift
//  boringNotch
//
//  Slim row under the closed notch, like CodexBar's menu-bar items
//  (logo + %) but aggregated across every account per provider.
//  Adds height only — the notch never gets wider.
//

import SwiftUI

struct CodexBarStrip: View {
    static let height: CGFloat = 14

    let stats: [CodexBarManager.StripStat]
    @ObservedObject private var manager = CodexBarManager.shared

    private struct Style {
        let itemSpacing: CGFloat
        let iconSpacing: CGFloat
        let iconSize: CGFloat
        let fontSize: CGFloat
    }

    var body: some View {
        // Pick the roomiest spacing/size tier where every percentage renders in full.
        // Without fixedSize + ViewThatFits, HStack shrinks and truncates only the widest
        // label (e.g. "100%" -> "10...") when 4+ providers exceed the closed notch width.
        ViewThatFits(in: .horizontal) {
            row(Style(itemSpacing: 10, iconSpacing: 3, iconSize: 10, fontSize: 9.5))
            row(Style(itemSpacing: 7, iconSpacing: 2.5, iconSize: 10, fontSize: 9.5))
            row(Style(itemSpacing: 5, iconSpacing: 2, iconSize: 10, fontSize: 9.5))
            row(Style(itemSpacing: 4.5, iconSpacing: 1.5, iconSize: 9.5, fontSize: 9.0))
            row(Style(itemSpacing: 3.5, iconSpacing: 1.5, iconSize: 9, fontSize: 8.5))
            row(Style(itemSpacing: 3.5, iconSpacing: 1, iconSize: 8, fontSize: 7.5))
            row(Style(itemSpacing: 2.5, iconSpacing: 1, iconSize: 7.5, fontSize: 7.0))
            UniformFit {
                row(Style(itemSpacing: 2.5, iconSpacing: 1, iconSize: 7.5, fontSize: 7.0))
            }
        }
    }

    private func row(_ style: Style) -> some View {
        HStack(spacing: style.itemSpacing) {
            ForEach(stats) { stat in
                HStack(spacing: style.iconSpacing) {
                    ProviderLogo(provider: stat.provider, size: style.iconSize)
                        .foregroundStyle(Color.white.opacity(0.9))
                    Text(AIUsageFormat.percent(stat.usedPercent))
                        .font(.system(size: style.fontSize, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(stat.usedPercent >= 90 ? Color.red.opacity(0.95) : Color.white.opacity(0.85))
                        .fixedSize()
                }
                .help("\(AIProviderStyle.name(for: stat.provider)): \(AIUsageFormat.percent(stat.usedPercent)) used on average across \(stat.accounts) account\(stat.accounts == 1 ? "" : "s")")
            }
        }
        .fixedSize()
    }
}

private struct StripWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Last-resort fallback for 5+ wide providers: scales the entire row uniformly to fit.
private struct UniformFit<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var contentWidth: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let scale = contentWidth > geo.size.width && contentWidth > 0
                ? geo.size.width / contentWidth
                : 1
            content()
                .fixedSize()
                .background(
                    GeometryReader { inner in
                        Color.clear.preference(key: StripWidthKey.self, value: inner.size.width)
                    }
                )
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .onPreferenceChange(StripWidthKey.self) { contentWidth = $0 }
    }
}

/// CodexBar's real provider logo; a coloured dot until it has loaded.
struct ProviderLogo: View {
    let provider: String
    var size: CGFloat = 10
    @ObservedObject private var manager = CodexBarManager.shared

    var body: some View {
        if let image = manager.icons[provider] {
            Image(nsImage: image)
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
        } else {
            Circle()
                .fill(AIProviderStyle.tint(for: provider))
                .frame(width: size * 0.6, height: size * 0.6)
                .frame(width: size, height: size)
        }
    }
}
