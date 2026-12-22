//
//  ExampleHeadersCard.swift
//  TGCardViewController
//
//  Copyright © 2026 SkedGo Pty Ltd. All rights reserved.
//

import UIKit

import TGCardViewController

/// Lists every kind of card header, each opening a card that uses it.
class ExampleHeadersCard: TGTableCard {

  fileprivate let source = HeadersDataSource()

  init() {
    super.init(title: "Headers", dataSource: source, delegate: source)

    source.onSelect = { [weak self] item in
      switch item.destination {
      case .card(let make):
        self?.controller?.push(make())
      case .systemSheet(let make):
        self?.controller?.present(make(), animated: true)
      }
    }
  }

  /// The examples use the default style, rather than the custom one of the
  /// card that pushed this one
  override func copyStyling(to card: TGCard) {
    card.style = .default
  }
  
  override func didBuild(tableView: UITableView) {
    super.didBuild(tableView: tableView)
    tableView.backgroundColor = .clear
  }

}

// MARK: - Variants

private struct HeaderVariant {
  enum Destination {
    case card(() -> TGCard)
    case systemSheet(() -> UIViewController)
  }
  
  let title: String
  let detail: String
  let destination: Destination
  
  init(title: String, detail: String, makeCard: @escaping () -> TGCard) {
    self.title = title
    self.detail = detail
    self.destination = .card(makeCard)
  }
  
  init(title: String, detail: String, makeSheet: @escaping () -> UIViewController) {
    self.title = title
    self.detail = detail
    self.destination = .systemSheet(makeSheet)
  }
}

private extension HeaderVariant {

  static var all: [HeaderVariant] {
    var variants: [HeaderVariant] = [
      HeaderVariant(title: "Title", detail: ".default(title)") {
        TGPlainCard(
          title: "Title",
          contentView: explanation("The default header: a title and a close button.")
        )
      },
      HeaderVariant(title: "Title and subtitle", detail: ".default(title, subtitle)") {
        TGPlainCard(
          title: "Title",
          subtitle: "Subtitle",
          contentView: explanation("The default header with a subtitle below the title.")
        )
      },
      HeaderVariant(title: "Title, subtitle and accessory", detail: ".default(title, subtitle, accessory)") {
        // The accessory gets the card's full width, so it brings its own margins
        let picker = UISegmentedControl(items: ["Day", "Week", "Month"])
        picker.selectedSegmentIndex = 0
        let accessory = UIStackView(arrangedSubviews: [picker])
        accessory.isLayoutMarginsRelativeArrangement = true
        accessory.directionalLayoutMargins = .init(top: 4, leading: 20, bottom: 8, trailing: 20)
        return TGPlainCard(
          title: "Title",
          subtitle: "Subtitle",
          contentView: explanation("The default header with an accessory view below the subtitle, here a segmented control."),
          accessoryView: accessory
        )
      },
      HeaderVariant(title: "Long title", detail: ".default(title), wrapping") {
        TGPlainCard(
          title: "A long title that wraps onto a second line next to the close button",
          subtitle: "And a subtitle that is long enough to wrap onto another line, too",
          contentView: explanation("How the default header fits long text beside the close button.")
        )
      },
      HeaderVariant(title: "No title", detail: ".none") {
        NoTitleCard()
      },
      HeaderVariant(title: "Custom title view", detail: ".custom(view, dismissButton:) and a header view") {
        ExampleCustomTitleCard()
      },
    ]

    if #available(iOS 16.0, *) {
      variants.append(HeaderVariant(title: "SwiftUI title", detail: ".customExtended(view)") {
        ExampleChildCard()
      })
    }

    variants.append(HeaderVariant(title: "Page header", detail: "TGPageCard with TGPageHeaderView") {
      ExamplePageCard()
    })

    variants.append(HeaderVariant(title: "Pages with short content", detail: "TGPageCard with .default titles") {
      ShortPagesCard()
    })
    
    if #available(iOS 26.0, *) {
      variants.append(HeaderVariant(title: "System sheet, for comparison", detail: "UINavigationController in a sheet", makeSheet: {
        SystemSheetExample.make()
      }))
    }

    return variants
  }

}

/// A system sheet with a navigation bar, to compare the cards' headers with
@available(iOS 26.0, *)
private class SystemSheetExample: UIViewController {
  
  static func make() -> UIViewController {
    let navigation = UINavigationController(rootViewController: SystemSheetExample())
    navigation.navigationBar.prefersLargeTitles = true
    navigation.modalPresentationStyle = .pageSheet
    navigation.sheetPresentationController?.detents = [.medium(), .large()]
    navigation.sheetPresentationController?.prefersGrabberVisible = true
    return navigation
  }
  
  override func viewDidLoad() {
    super.viewDidLoad()
    
    title = "Title"
    navigationItem.subtitle = "Subtitle"
    navigationItem.largeTitleDisplayMode = .inline
    navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
      self?.dismiss(animated: true)
    })
    
    view.backgroundColor = .systemBackground
    let scrollView = UIScrollView()
    scrollView.alwaysBounceVertical = true
    scrollView.topEdgeEffect.style = .hard
    scrollView.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(scrollView)

    let content = explanation("A system sheet whose navigation bar has a large title, a subtitle and a close button, to compare with the cards' headers.")
    content.translatesAutoresizingMaskIntoConstraints = false
    scrollView.addSubview(content)

    NSLayoutConstraint.activate([
      scrollView.topAnchor.constraint(equalTo: view.topAnchor),
      scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      content.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
      content.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
      content.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
      content.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
      content.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
    ])
  }

}

/// A card without a title, which needs its own way to close
private class NoTitleCard: TGPlainCard {

  init() {
    let content = UIStackView()
    super.init(title: .none, contentView: content)

    let close = UIButton(configuration: .bordered(), primaryAction: UIAction(title: "Close Card") { [weak self] _ in
      self?.controller?.pop()
    })

    content.axis = .vertical
    content.alignment = .leading
    content.spacing = 16
    content.addArrangedSubview(explanationLabel("A card without a header. It has to offer its own way to close, like this button."))
    content.addArrangedSubview(close)
    content.isLayoutMarginsRelativeArrangement = true
    content.directionalLayoutMargins = .init(top: 20, leading: 16, bottom: 20, trailing: 16)
  }

}

/// Pages with default titles and content that's shorter than the card, to check
/// that the card collapses to the title of the current page, and that short
/// content fills the space below the title without scrolling
private class ShortPagesCard: TGPageCard {

  init() {
    let accessory = UILabel()
    accessory.text = "Tall accessory"
    accessory.textAlignment = .center
    accessory.backgroundColor = .systemTeal.withAlphaComponent(0.3)
    accessory.heightAnchor.constraint(equalToConstant: 200).isActive = true

    super.init(cards: [
      TGPlainCard(
        title: "Tall header",
        contentView: Self.makeContent(),
        accessoryView: accessory,
        mapManager: TGMapManager.nuremberg
      ),
      TGPlainCard(
        title: "Title only",
        contentView: Self.makeContent(),
        mapManager: TGMapManager.sydney
      ),
    ], includeHeader: false)
  }

  /// Marks where the content starts and ends
  private static func makeContent() -> UIView {
    let top = explanationLabel("Top of the content. Collapsed, the card should show the title. Extended, it shouldn't scroll, and the end of the content should be visible.")
    let bottom = explanationLabel("End of the content")

    let content = UIStackView(arrangedSubviews: [top, UIView(), bottom])
    content.axis = .vertical
    content.isLayoutMarginsRelativeArrangement = true
    content.directionalLayoutMargins = .init(top: 8, leading: 20, bottom: 8, trailing: 20)
    content.backgroundColor = .systemOrange.withAlphaComponent(0.2)
    return content
  }

}

private func explanationLabel(_ text: String) -> UILabel {
  let label = UILabel()
  label.text = text
  label.font = .preferredFont(forTextStyle: .body)
  label.adjustsFontForContentSizeCategory = true
  label.textColor = .secondaryLabel
  label.numberOfLines = 0
  return label
}

/// A short explanation of what a card's header shows, followed by enough
/// rows for the content to scroll under the header
private func explanation(_ text: String, rowCount: Int = 30) -> UIView {
  let stack = UIStackView()
  stack.axis = .vertical
  stack.isLayoutMarginsRelativeArrangement = true
  stack.directionalLayoutMargins = .init(top: 8, leading: 20, bottom: 20, trailing: 20)

  stack.addArrangedSubview(explanationLabel(text))
  stack.setCustomSpacing(16, after: stack.arrangedSubviews[0])

  for index in 1...rowCount {
    stack.addArrangedSubview(sampleRow("Row \(index)", showsSeparator: index < rowCount))
  }
  return stack
}

/// A list-style row with an optional hairline below it
private func sampleRow(_ text: String, showsSeparator: Bool) -> UIView {
  let label = UILabel()
  label.text = text
  label.font = .preferredFont(forTextStyle: .body)
  label.adjustsFontForContentSizeCategory = true
  label.textColor = .label

  let row = UIView()
  label.translatesAutoresizingMaskIntoConstraints = false
  row.addSubview(label)
  NSLayoutConstraint.activate([
    row.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
    label.leadingAnchor.constraint(equalTo: row.leadingAnchor),
    label.trailingAnchor.constraint(equalTo: row.trailingAnchor),
    label.topAnchor.constraint(greaterThanOrEqualTo: row.topAnchor, constant: 11),
    label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
  ])

  if showsSeparator {
    let separator = UIView()
    separator.backgroundColor = .separator
    separator.translatesAutoresizingMaskIntoConstraints = false
    row.addSubview(separator)
    NSLayoutConstraint.activate([
      separator.leadingAnchor.constraint(equalTo: row.leadingAnchor),
      separator.trailingAnchor.constraint(equalTo: row.trailingAnchor),
      separator.bottomAnchor.constraint(equalTo: row.bottomAnchor),
      separator.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale),
    ])
  }
  return row
}

// MARK: - Data source

private class HeadersDataSource: NSObject, UITableViewDataSource, UITableViewDelegate {

  let items = HeaderVariant.all
  var onSelect: ((HeaderVariant) -> Void)?

  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    items.count
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
    let item = items[indexPath.row]
    var content = cell.defaultContentConfiguration()
    content.text = item.title
    content.secondaryText = item.detail
    content.secondaryTextProperties.color = .secondaryLabel
    content.secondaryTextProperties.font = .monospacedSystemFont(ofSize: UIFont.smallSystemFontSize, weight: .regular)
    cell.contentConfiguration = content
    cell.accessoryType = .disclosureIndicator
    cell.backgroundColor = .clear
    return cell
  }

  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    onSelect?(items[indexPath.row])
  }

}
