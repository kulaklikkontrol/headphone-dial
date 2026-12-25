// Rows whose texts are never cut: some languages are much longer than others, and the window can be
// made as narrow as 520 points.
import SwiftUI

/// Two views in a row: a label and a control or badge that always gets the width it asks for. The
/// label wraps beside it; when too little room is left for the label, the second view moves below it.
struct RoomyRow: Layout {
    var spacing: CGFloat = 12
    var lineSpacing: CGFloat = 5
    /// The narrowest a wrapped label may get beside the second view.
    var minLabelWidth: CGFloat = 150
    var alignment: VerticalAlignment = .center

    static func isSideBySide(width: CGFloat, label: CGFloat, control: CGFloat, spacing: CGFloat, minLabelWidth: CGFloat) -> Bool {
        width - spacing - control >= min(label, minLabelWidth)
    }

    private struct Plan { var sideBySide: Bool; var label: CGSize; var control: CGSize; var width: CGFloat }

    private func plan(_ proposal: ProposedViewSize, _ subviews: Subviews) -> Plan {
        let label = subviews[0].sizeThatFits(.unspecified), control = subviews[1].sizeThatFits(.unspecified)
        guard let width = proposal.width, width.isFinite else {
            return Plan(sideBySide: true, label: label, control: control, width: label.width + spacing + control.width)
        }
        let beside = Self.isSideBySide(width: width, label: label.width, control: control.width, spacing: spacing, minLabelWidth: minLabelWidth)
        let room = ProposedViewSize(width: beside ? width - spacing - control.width : width, height: nil)
        let fitted = control.width <= width ? control : subviews[1].sizeThatFits(ProposedViewSize(width: width, height: nil))
        return Plan(sideBySide: beside, label: subviews[0].sizeThatFits(room), control: fitted, width: width)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let p = plan(proposal, subviews)
        return CGSize(width: p.width, height: p.sideBySide ? max(p.label.height, p.control.height)
                                                           : p.label.height + lineSpacing + p.control.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let p = plan(ProposedViewSize(width: bounds.width, height: nil), subviews)
        func y(_ size: CGSize) -> CGFloat { alignment == .top ? bounds.minY : bounds.midY - size.height / 2 }
        subviews[0].place(at: CGPoint(x: bounds.minX, y: p.sideBySide ? y(p.label) : bounds.minY), proposal: ProposedViewSize(p.label))
        subviews[1].place(at: CGPoint(x: bounds.maxX - p.control.width, y: p.sideBySide ? y(p.control) : bounds.maxY - p.control.height),
                          proposal: ProposedViewSize(p.control))
    }
}

/// A menu picker for the settings forms that shows the whole selected choice.
struct RowPicker<Value: Hashable, Choices: View>: View {
    let title: Text
    @Binding var selection: Value
    @ViewBuilder let choices: Choices

    init(_ title: Text, selection: Binding<Value>, @ViewBuilder choices: () -> Choices) {
        self.title = title
        _selection = selection
        self.choices = choices()
    }

    init(_ title: LocalizedStringKey, selection: Binding<Value>, @ViewBuilder choices: () -> Choices) {
        self.init(Text(title), selection: selection, choices: choices)
    }

    var body: some View {
        RoomyRow {
            title.fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)   // the picker carries the same label
            Picker(selection: $selection) { choices } label: { title }
                .labelsHidden()
                .fixedSize()
        }
    }
}

/// The headphones' name in the headers: large when it fits, smaller and on two lines when it is long.
struct DeviceNameText: View {
    let name: String
    var weight: Font.Weight = .bold

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(verbatim: name).font(.title2.weight(weight)).lineLimit(1)
            Text(verbatim: name).font(.title3.weight(weight)).lineLimit(1)
            Text(verbatim: name).font(.headline.weight(weight)).lineLimit(2).minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .help(name)
    }
}
