import AppKit
import GrabberKit
import SwiftUI

struct DownloadsGridTokens {
    let ground: NSColor
    let panelSolid: NSColor
    let panel: NSColor
    let panelHi: NSColor
    let stroke: NSColor
    let hair: NSColor
    let text: NSColor
    let dim: NSColor
    let faint: NSColor
    let accent: NSColor
    let accentInk: NSColor
    let accent2: NSColor
    let warn: NSColor
    let danger: NSColor
    let dangerInk: NSColor
    let barFillStart: NSColor
    let barFillEnd: NSColor
    let hairlineWidth: CGFloat
    let controlBorderWidth: CGFloat
    let iconTheme: Theme

    let cell: NSFont
    let body13Semibold: NSFont
    let body12Medium: NSFont
    let header: NSFont
    let data: NSFont

    nonisolated(unsafe) static let aurora = make(theme: Theme(.aurora))

    static func make(theme: Theme) -> DownloadsGridTokens {
        let palette = theme.palette
        return DownloadsGridTokens(
            ground: NSColor.palette(palette.ground),
            panelSolid: NSColor.palette(palette.panelSolid),
            panel: NSColor.palette(palette.panel),
            panelHi: NSColor.palette(palette.panelHi),
            stroke: NSColor.palette(palette.stroke),
            hair: NSColor.palette(palette.hair),
            text: NSColor.palette(palette.text),
            dim: NSColor.palette(palette.dim),
            faint: NSColor.palette(palette.faint),
            accent: NSColor.palette(palette.accent),
            accentInk: NSColor.palette(palette.accentInk),
            accent2: NSColor.palette(palette.accent2),
            warn: NSColor.palette(palette.warn),
            danger: NSColor.palette(palette.danger),
            dangerInk: NSColor.palette(palette.dangerInk),
            barFillStart: NSColor.palette(palette.barFillStart),
            barFillEnd: NSColor.palette(palette.barFillEnd),
            hairlineWidth: theme.hairlineWidth,
            controlBorderWidth: theme.controlBorderWidth,
            iconTheme: theme,
            cell: theme.nsFont(.body),
            body13Semibold: theme.nsFont(.bodyStrong),
            body12Medium: theme.nsFont(.button),
            header: theme.nsFont(.tableHeader),
            data: theme.nsFont(.data)
        )
    }

    func statusDotColor(for state: JobState) -> NSColor {
        switch state {
        case .queued: accent2
        case .probing, .running: accent
        case .paused, .waitingForNetwork: dim
        case .cooldown: warn
        case .failed: danger
        case .completed, .cancelled: dim
        }
    }

    func statusTextColor(for state: JobState) -> NSColor {
        switch state {
        case .failed: dangerInk
        case .completed, .cancelled: dim
        default: text
        }
    }
}
