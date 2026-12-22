//
//  TGCardDefaultTitleView.swift
//  TGCardViewController
//
//  Created by Kuan Lun Huang on 10/4/18.
//  Copyright © 2018 SkedGo Pty Ltd. All rights reserved.
//

import UIKit

class TGCardDefaultTitleView: UIView, TGPreferrableView {
  
  @IBOutlet weak var topLevelStack: UIStackView!
  @IBOutlet weak var labelStack: UIStackView!
  @IBOutlet weak var titleLabel: UILabel!
  @IBOutlet weak var subtitleLabel: UILabel!
  @IBOutlet weak var dismissButton: UIButton!
  @IBOutlet weak var accessoryViewContainer: UIView!
  
  @IBOutlet weak var topLevelTopConstraint: NSLayoutConstraint!
  @IBOutlet weak var labelStackLeadingConstraint: NSLayoutConstraint!
  @IBOutlet weak var innerTrailingConstraint: NSLayoutConstraint!
  
  // By default, the top level stack snaps to all edges
  // of the default title view. The space to the bottom
  // edge is exposed, so that we can allow the accessory
  // view to set its desired spacing.
  @IBOutlet private weak var topLevelStackBottomSpace: NSLayoutConstraint!

  // Align the top of the close button with the title's, and the labels with
  // the top and bottom of the row they share with the close button
  @IBOutlet private weak var dismissButtonTopConstraint: NSLayoutConstraint!
  @IBOutlet private weak var labelStackTopConstraint: NSLayoutConstraint!
  @IBOutlet private weak var labelStackBottomConstraint: NSLayoutConstraint!

  override func awakeFromNib() {
    super.awakeFromNib()

    if #available(iOS 26.0, *) {
      // Like a sheet's navigation bar with an inline large title: 20 pt
      // margins, and the title and subtitle centred on the close button
      topLevelTopConstraint.constant = 4 // 20 pt below the sheet's top edge
      labelStackLeadingConstraint.constant = 20
      innerTrailingConstraint.constant = 20 + TGVerticalBarItemsView.itemSize / 2
      centreLabelsOnDismissButton()
    } else {
      topLevelTopConstraint.constant = 8
      labelStackLeadingConstraint.constant = 16
      innerTrailingConstraint.constant = 28
    }
    
    // Here we set the minimum width and height to provide sufficient hit
    // target. The priority is lowered because we may need to hide the
    // button and in such case, stack view will reduce its size to zero,
    // hence creating conflicting constraints.
    let widthConstraint = dismissButton.widthAnchor.constraint(equalToConstant: 44)
    widthConstraint.priority = .defaultHigh
    widthConstraint.isActive = true
    
    let heightConstraint = dismissButton.heightAnchor.constraint(equalToConstant: 44)
    heightConstraint.priority = .defaultHigh
    heightConstraint.isActive = true
  }

  /// Centres the title and subtitle vertically on the close button, while
  /// they're shorter than it. Taller ones, such as a title wrapping onto
  /// several lines, keep the close button level with their top.
  private func centreLabelsOnDismissButton() {
    guard let row = labelStack.superview else { return }

    NSLayoutConstraint.deactivate([dismissButtonTopConstraint, labelStackTopConstraint, labelStackBottomConstraint])

    let centre = dismissButton.centerYAnchor.constraint(equalTo: labelStack.centerYAnchor)
    centre.priority = .defaultHigh
    let rowHugsLabels = row.bottomAnchor.constraint(equalTo: labelStack.bottomAnchor)
    rowHugsLabels.priority = .defaultLow
    let rowHugsButton = row.bottomAnchor.constraint(equalTo: dismissButton.bottomAnchor)
    rowHugsButton.priority = .defaultLow

    NSLayoutConstraint.activate([
      dismissButton.topAnchor.constraint(equalTo: row.topAnchor),
      dismissButton.topAnchor.constraint(lessThanOrEqualTo: labelStack.topAnchor),
      labelStack.bottomAnchor.constraint(lessThanOrEqualTo: row.bottomAnchor),
      dismissButton.bottomAnchor.constraint(lessThanOrEqualTo: row.bottomAnchor),
      centre,
      rowHugsLabels,
      rowHugsButton,
    ])
  }

  var preferredView: UIView? {
    titleLabel ?? subtitleLabel
  }
  
  override var accessibilityElements: [Any]? {
    get {
      [ dismissButton,
        titleLabel,
        subtitleLabel,
        accessoryViewContainer
      ].compactMap { $0 }
    }
    set { }
  }
  
  // MARK: - Creating New Views
  
  static func newInstance() -> TGCardDefaultTitleView {
    // swiftlint:disable force_cast
    return TGCardViewController.bundle.loadNibNamed("TGCardDefaultTitleView", owner: self, options: nil)?.first as! TGCardDefaultTitleView
    // swiftlint:enable force_cast

  }
  
  // MARK: - Content Configuration
  
  var accessoryView: UIView? {
    get {
      return accessoryViewContainer.subviews.first
    }
    set {
      // Start clean
      accessoryViewContainer.subviews.forEach { $0.removeFromSuperview() }
      
      guard let newView = newValue else {
        accessoryViewContainer.isHidden = true
        topLevelStack.spacing = 0
        
        // If an accessory view is not provided, use a default
        // spacing to the bottom edge of the title view.
        topLevelStackBottomSpace.constant = 16
        return
      }
      
      accessoryViewContainer.addSubview(newView)
      newView.snap(to: accessoryViewContainer)
      accessoryViewContainer.isHidden = false
      topLevelStack.spacing = 16
      
      // If accessory view is present, let is specify the needed
      // spacing to the bottom edge of the title view.
      topLevelStackBottomSpace.constant = 0
      
      setNeedsLayout()
    }
  }

  func prepare(title: String, subtitle: String?, style: TGCardStyle) {
    configure(title: title, subtitle: subtitle, style: style, isInitial: true)
  }


  func update(title: String, subtitle: String?, style: TGCardStyle) {
    configure(title: title, subtitle: subtitle, style: style, isInitial: false)
  }

  private func configure(title: String, subtitle: String?, style: TGCardStyle, isInitial: Bool) {
    titleLabel.text = title
    let hasSubtitle = !(subtitle?.isEmpty ?? true)
    titleLabel.font = hasSubtitle ? (style.titleFontWithSubtitle ?? style.titleFont) : style.titleFont
    titleLabel.textColor = style.titleTextColor
    
    subtitleLabel.text = subtitle
    subtitleLabel.font = style.subtitleFont
    subtitleLabel.textColor = style.subtitleTextColor
    
    if isInitial {
      dismissButton.isHidden = false
      TGCard.configureCloseButton(dismissButton, style: style)
    }
  }
  
}

extension TGCardDefaultTitleView: TGInteractiveCardTitle {
  
  func interactiveFrames(relativeTo cardView: TGCardView) -> [CGRect] {
    guard let accessory = accessoryViewContainer.subviews.first else { return [] }
    return [accessoryViewContainer.convert(accessory.frame, to: cardView)]
  }
  
}
