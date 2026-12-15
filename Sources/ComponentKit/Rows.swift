import DesignKit
import SwiftUI

/// Rows on one surface card, a hairline between each, with an optional heading above and a note below, as a group
/// in a settings screen.
public struct RowGroup<Content: View>: View {
    private let title: String?
    private let footer: String?
    private let content: Content
    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - title: A heading above the card, already localized.
    ///   - footer: A note under the card, already localized.
    public init(_ title: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.s) {
            if let title {
                Text(title)
                    .themeFont(.headline)
                    .foregroundStyle(theme.colors.textPrimary)
                    .padding(.horizontal, theme.spacing.l)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) {
                Group(subviews: content) { rows in
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 {
                            Divider().overlay(theme.colors.border).padding(.leading, theme.spacing.l)
                        }
                        row
                    }
                }
            }
            .background(theme.colors.surface, in: RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous))
            if let footer {
                Text(footer)
                    .themeFont(.callout)
                    .foregroundStyle(theme.colors.textSecondary)
                    .padding(.horizontal, theme.spacing.l)
            }
        }
    }
}

/// A label with its value beside it. At accessibility text sizes the value goes under the label, as in iOS
/// Settings: side by side, the two would split the width and break short words. VoiceOver reads the row as one
/// element; given plain text, the title is its label and the value its value, as in iOS Settings.
public struct ValueRow<Label: View, Value: View>: View {
    private let label: Label
    private let value: Value
    /// The title and value as text, when the row was made from text: VoiceOver's label and value.
    let spoken: (label: String, value: String)?
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(@ViewBuilder label: () -> Label, @ViewBuilder value: () -> Value) {
        self.init(label: label(), value: value(), spoken: nil)
    }

    init(label: Label, value: Value, spoken: (label: String, value: String)?) {
        self.label = label
        self.value = value
        self.spoken = spoken
    }

    public var body: some View {
        let styledLabel = label.themeFont(.body).foregroundStyle(theme.colors.textPrimary)
        let styledValue = value.themeFont(.body).foregroundStyle(theme.colors.textSecondary)
        Group {
            if RowLayout(dynamicTypeSize: dynamicTypeSize).stacks {
                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    styledLabel
                    styledValue
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: theme.spacing.s) {
                    styledLabel
                    Spacer(minLength: theme.spacing.s)
                    styledValue.multilineTextAlignment(.trailing)
                }
            }
        }
        .rowPadding()
        .modifier(ValueRowAccessibility(spoken: spoken))
    }
}

public extension ValueRow where Label == Text, Value == Text {
    /// - Parameters:
    ///   - title: What the value is, already localized.
    ///   - value: The value, formatted and localized.
    init(_ title: String, value: String) {
        self.init(label: Text(title), value: Text(value), spoken: (title, value))
    }
}

/// A value row as one VoiceOver element. Joined into one label, a title and a value such as "版本、1.0" fail the
/// audit as not human-readable, so text rows give them as the label and the value.
private struct ValueRowAccessibility: ViewModifier {
    let spoken: (label: String, value: String)?

    func body(content: Content) -> some View {
        if let spoken {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(spoken.label))
                .accessibilityValue(Text(spoken.value))
        } else {
            content.accessibilityElement(children: .combine)
        }
    }
}

/// A setting that's on or off: a title, an optional line about it, and a switch in the theme's primary colour.
/// VoiceOver reads the title and description as the switch's label.
public struct ToggleRow: View {
    private let title: String
    private let description: String?
    @Binding private var isOn: Bool
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - title: The setting's name, already localized.
    ///   - description: What turning it on does, already localized.
    public init(_ title: String, description: String? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.description = description
        _isOn = isOn
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text(title)
                    .themeFont(.body)
                    .foregroundStyle(isEnabled ? theme.colors.textPrimary : theme.colors.textSecondary)
                if let description {
                    Text(description)
                        .themeFont(.callout)
                        .foregroundStyle(theme.colors.textSecondary)
                }
            }
        }
        .tint(theme.colors.primary)
        .rowPadding()
    }
}

/// A row that opens another screen: a title, the current value if there is one, and a chevron pointing forward
/// (left in right-to-left languages). The whole row is the button.
public struct LinkRow: View {
    private let title: String
    private let value: String?
    private let systemImage: String?
    private let action: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - title: The screen or setting the row opens, already localized.
    ///   - value: The setting's current value, already localized ("English", "Off").
    ///   - systemImage: An SF Symbol before the title.
    public init(_ title: String, value: String? = nil, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.value = value
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: theme.spacing.m) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .themeFont(.body)
                        .foregroundStyle(theme.colors.textSecondary)
                        .accessibilityHidden(true)
                }
                if RowLayout(dynamicTypeSize: dynamicTypeSize).stacks {
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        titleText
                        valueText
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    titleText
                    Spacer(minLength: theme.spacing.s)
                    valueText.multilineTextAlignment(.trailing)
                }
                Image(systemName: "chevron.forward")
                    .themeFont(.callout)
                    .foregroundStyle(theme.colors.textSecondary)
                    .accessibilityHidden(true)
            }
            .rowPadding()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var titleText: some View {
        Text(title).themeFont(.body).foregroundStyle(theme.colors.textPrimary)
    }

    @ViewBuilder private var valueText: some View {
        if let value {
            Text(value).themeFont(.body).foregroundStyle(theme.colors.textSecondary)
        }
    }
}

/// One choice in a list where one is picked, such as a language or a sort order: a title, an optional line under
/// it, and a check on the chosen one. VoiceOver reads the chosen row as selected.
public struct OptionRow: View {
    private let title: String
    private let detail: String?
    private let isSelected: Bool
    private let languageIdentifier: String?
    private let action: () -> Void
    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - title: The choice, already localized.
    ///   - detail: A line under the title, already localized.
    ///   - isSelected: Whether this is the chosen one.
    ///   - languageIdentifier: The language the title is written in, when it isn't the app's ("es" for "Español"),
    ///     so VoiceOver speaks it in that language.
    public init(_ title: String, detail: String? = nil, isSelected: Bool, languageIdentifier: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.detail = detail
        self.isSelected = isSelected
        self.languageIdentifier = languageIdentifier
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: theme.spacing.s) {
                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    Text(spokenTitle)
                        .themeFont(isSelected ? .headline : .body)
                        .foregroundStyle(theme.colors.textPrimary)
                    if let detail {
                        Text(detail)
                            .themeFont(.callout)
                            .foregroundStyle(theme.colors.textSecondary)
                    }
                }
                Spacer(minLength: theme.spacing.s)
                if isSelected {
                    Image(systemName: "checkmark")
                        .themeFont(.headline)
                        .foregroundStyle(theme.colors.primary)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rowPadding()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var spokenTitle: AttributedString {
        var text = AttributedString(title)
        if let languageIdentifier {
            text.languageIdentifier = languageIdentifier
        }
        return text
    }
}

/// How a row lays out its label and value at a text size.
struct RowLayout: Equatable {
    let dynamicTypeSize: DynamicTypeSize

    /// At accessibility sizes the value goes under the label instead of beside it.
    var stacks: Bool { dynamicTypeSize.isAccessibilitySize }
}

private struct RowPadding: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, theme.spacing.l)
            .padding(.vertical, theme.spacing.m)
            .frame(minHeight: 44) // values: minimum tap target
    }
}

extension View {
    /// The padding every row has, with a 44-point minimum height.
    func rowPadding() -> some View {
        modifier(RowPadding())
    }
}
