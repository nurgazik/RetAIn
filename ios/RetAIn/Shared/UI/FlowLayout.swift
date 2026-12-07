import SwiftUI

/// Lays views out left to right, wrapping to a new line when the next one doesn't fit; each line's
/// views share a text baseline, like words in a paragraph. A view wider than a whole line (a long synonym
/// phrase at a large text size, D92) is offered the line's width, so it wraps inside itself.
/// Used by the fill-in sentence and the word card's similar words.
struct FlowLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    private struct Line {
        var items: [(index: Int, x: CGFloat, baseline: CGFloat, proposal: ProposedViewSize)] = []
        var y: CGFloat = 0, width: CGFloat = 0, ascent: CGFloat = 0, descent: CGFloat = 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let lines = arrange(subviews, width: proposal.width ?? .infinity)
        let last = lines.last.map { $0.y + $0.ascent + $0.descent } ?? 0
        return CGSize(width: lines.map(\.width).max() ?? 0, height: last)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for line in arrange(subviews, width: bounds.width) {
            for item in line.items {
                subviews[item.index].place(at: CGPoint(x: bounds.minX + item.x, y: bounds.minY + line.y + line.ascent - item.baseline),
                                           proposal: item.proposal)
            }
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Line] {
        var lines = [Line()]
        for (index, view) in subviews.enumerated() {
            var proposal = ProposedViewSize.unspecified
            var d = view.dimensions(in: proposal)
            if d.width > width { proposal = ProposedViewSize(width: width, height: nil); d = view.dimensions(in: proposal) }
            let baseline = d[.firstTextBaseline]
            if !lines[lines.count - 1].items.isEmpty, lines[lines.count - 1].width + spacing + d.width > width {
                let above = lines[lines.count - 1]
                lines.append(Line(y: above.y + above.ascent + above.descent + lineSpacing))
            }
            var line = lines[lines.count - 1]
            let x = line.items.isEmpty ? 0 : line.width + spacing
            line.items.append((index, x, baseline, proposal))
            line.width = x + d.width
            line.ascent = max(line.ascent, baseline)
            line.descent = max(line.descent, d.height - baseline)
            lines[lines.count - 1] = line
        }
        return lines
    }
}
