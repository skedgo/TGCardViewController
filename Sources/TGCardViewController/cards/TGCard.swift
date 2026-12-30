//
//  TGCard.swift
//  TGCardViewController
//
//  Created by Adrian Schoenig on 9/3/17.
//  Copyright © 2017 SkedGo Pty Ltd. All rights reserved.
//

import UIKit
import SwiftUI

/// A card representing the content currently displayed
///
/// - warning: In normal usage, you won't use this
///     directly nor will you subclass this direct.
///     Instead you'll use the subclasses:
///
/// - `TGPlainCard`: For cards with a title and a content view
/// - `TGTableCard`: For cards with a title and table view as the content
/// - `TGCollectionCard`: For cards with a title and collection view as the
///      content
/// - `TGPageCard`: For displaying several cards on the same hierarchy,
///      allowing to swipe between them.
///
/// See those classes for more information and how to use them.
///
/// - note: This is a `UIResponder` which is usefulf or supporting per-card
///     keyboard shortcuts. Thusly subclasses NSObject to make it easy to
///     implement various UIKit protocols in subclasses.
open class TGCard: UIResponder, TGPreferrableView {
  
  /// Enumeration of supported "title" configurations, i.e., what goes at the
  /// top of the card
  public enum CardTitle {
    /// Default title consisting of localized title, optional subtitle, optional
    /// accessory view
    case `default`(String, String? = nil, UIView? = nil)
    
    /// A customised title of your choosing. In this case, you can optionally
    /// provide a (reference to a) dismiss button. If you don't provide this,
    /// make sure to add a way to dismiss this card and call `controller?.pop()`
    /// when appropriate. You can use `TGCard.closeButtonImage` if you want to
    /// use the default style.
    ///
    /// On iOS 26 and later, the card's content scrolls under the title, so
    /// give the title a clear background.
    case custom(UIView, dismissButton: UIButton? = nil)
    
    /// A customised SwiftUI title of your choosing. The header follows the
    /// title's height, also when that changes later. The card's content
    /// scrolls under it, also before iOS 26.
    ///
    /// Provide `collapsedHeight` for how much of the title, from its top,
    /// shows when the card is collapsed in a system sheet; the sheet then adds
    /// as much space below that as there is above the title. Without it, the
    /// card looks for what the title draws, which it can't find for most
    /// SwiftUI views.
    case customView(any View, collapsedHeight: CGFloat? = nil)
    
    /// No title at all. Make sure to call `controller?.pop()`
    /// when appropriate.
    case none
    
    @available(*, deprecated, renamed: "customView(_:collapsedHeight:)")
    public static func customExtended(_ view: any View, collapsedHeight: CGFloat? = nil) -> CardTitle {
      .customView(view, collapsedHeight: collapsedHeight)
    }
    
    /// Whether the card's content scrolls under the title. On iOS 26 and
    /// later, for every title; before that, only for a SwiftUI title.
    var isExtended: Bool {
      switch self {
      case .customView: return true
      case .default, .custom: return usesScrollEdgeEffect
      case .none: return false
      }
    }

    /// Whether content that scrolls under the title fades out behind it, like
    /// under a sheet's navigation bar, rather than a separator showing below
    /// the title. On iOS 26 and later, for every title.
    var usesScrollEdgeEffect: Bool {
      if case .none = self { return false }
      if #available(iOS 26.0, visionOS 26.0, *) {
        return true
      } else {
        return false
      }
    }
  }
  
  /// The default image for the close button on a card, with default color
  @available(*, deprecated, message: "Use `configureCloseButton` instead.")
  public static let closeButtonImage = TGCardStyleKit.imageOfCardCloseIcon()

  /// The default image for the close button on a card, with custom background
  /// color
  @available(*, deprecated, message: "Use `configureCloseButton` instead.")
  public static func closeButtonImage(background: UIColor) -> UIImage {
    TGCardStyleKit.imageOfCardCloseIcon(closeButtonBackground: background)
  }
  
  /// This styles the default image for the close button on a card.
  ///
  /// Styling applies to the button image's background and cross colours.
  ///
  /// - Parameter style: The style to use
  /// - Returns: A styled icon for use in a close button on a card
  @available(*, deprecated, message: "Use `configureCloseButton` instead.")
  public static func closeButtonImage(style: TGCardStyle) -> UIImage {
    TGCardStyleKit.imageOfCardCloseIcon(
      closeButtonBackground: style.closeButtonBackgroundColor,
      closeButtonCross: style.closeButtonCrossColor
    )
  }
  
  public static func configureCloseButton(_ button: UIButton, style: TGCardStyle = .default) {
    if #available(iOS 26.0, *) {
      for state: UIControl.State in [.normal, .highlighted, .selected, .disabled, .focused] {
        button.setTitle(nil, for: state)
      }
      
      var config: UIButton.Configuration
#if os(visionOS)
      config = .bordered()
#else
      config = .glass()
#endif
      // Like the close button the system puts in a sheet's navigation bar,
      // `UIBarButtonItem(systemItem: .close)`: a 17 pt "xmark" centred in a
      // 44 pt glass circle
      config.title = nil
      config.image = UIImage(systemName: "xmark")
      config.imagePlacement = .all
      config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
      config.imagePadding = 0
      // The image view, with the symbol's padding, is about 22 pt square, so
      // this makes the button 44 pt without constraints
      config.contentInsets = .init(top: 11, leading: 11, bottom: 11, trailing: 11)
      config.cornerStyle = .capsule
      
      button.configuration = config
      // Some title views align the button's content to the top, which would
      // push the glyph off-centre whenever the button is taller than it
      button.contentHorizontalAlignment = .center
      button.contentVerticalAlignment = .center
      
    } else {
      let image = TGCardStyleKit.imageOfCardCloseIcon(
        closeButtonBackground: style.closeButtonBackgroundColor,
        closeButtonCross: style.closeButtonCrossColor
      )
      
      button.setImage(image, for: .normal)
      button.setTitle(nil, for: .normal)
    }
  }
  
  /// A default image for an arrow pointing up or down, similar to the close button image
  public static func arrowButtonImage(direction: TGArrowDirection, background: UIColor, arrow: UIColor) -> UIImage {
    switch direction {
    case .up:
      return TGCardStyleKit.imageOfCardArrowIcon(
        closeButtonBackground: background, closeButtonCross: arrow, arrowRotation: 0
      )
    case .down:
      return TGCardStyleKit.imageOfCardArrowIcon(
        closeButtonBackground: background, closeButtonCross: arrow, arrowRotation: 90
      )
    }
  }
  
  /// The card controller currently displaying the card
  ///
  /// Set by the card controller itself
  public weak var controller: TGCardViewController?
  
  /// Optional delegate for this card
  ///
  /// Typically, `TGCardViewController` will assign itself.
  public weak var delegate: TGCardDelegate?
  
  /// Title of the card
  public let title: CardTitle
  
  /// The preferred view to select using VoiceOver or similar technologies
  /// when this card appears.
  ///
  /// If this returns `nil`, then nothing will be passed by VoiceOver automatically
  /// and you should handle it yourself. Defaults to the underlying `TGCardView`'s
  /// `preferredView`.
  open var preferredView: UIView? {
    cardView?.preferredView
  }
  
  /// The manager that handles the content of the map for this card
  public var mapManager: TGCompatibleMapManager? {
    didSet {
      guard let oldValue = oldValue, mapManager !== oldValue else {
        return
      }
      delegate?.mapManagerDidChange(old: oldValue, for: self)
    }
  }
  
  /// The position to display the card in, when pushing
  ///
  /// Should only be modified until the card is first pushed.
  public var initialPosition: TGCardPosition?
  
  /// Whether the close button should be visible on the card title
  ///
  /// - Warning: Only has an impact if set right after initialisations and before
  ///   the card is pushed.
  public var showCloseButton = true
  
  // MARK: - Creating Cards
  
  /// Creates a new card
  ///
  /// - Parameters:
  ///   - title: Title to display
  ///   - mapManager:
  ///   - initialPosition: Position of the card when first pushed. Defaults
  ///       `.extended` if no map manager was provied.
  public init(
    title: CardTitle,
    mapManager: TGCompatibleMapManager? = nil,
    initialPosition: TGCardPosition? = nil
    ) {
    self.title = title
    self.mapManager = mapManager
    self.initialPosition = mapManager != nil ? initialPosition : .extended
  }
  
  // MARK: - Responder chain
  
  weak var parentCard: TGCard?
  
  open override var canBecomeFirstResponder: Bool {
    return true
  }
  
  open override var keyCommands: [UIKeyCommand]? {
    return []
  }
  
  open override var next: UIResponder? {
    return parentCard ?? controller
  }
  
  // MARK: - Creating Card Views.
  
  /// Each card can specify what to overlay on the top right of the map.
  ///
  /// - SeeAlso: `bottomMapToolBarItems`, if you want to overlay on the
  ///             bottom right of the map
  ///
  /// - warning: items are arranged vertically
  public var topMapToolBarItems: [UIView]?
  
  /// Each card can specify what to overlay on the bottom right of the map.
  ///
  ///- SeeAlso: `topMapToolBarItems`', if you want to overlay on the top
  ///            right of the map.
  ///
  /// - warning: items are arranged horizontally
  public var bottomMapToolBarItems: [UIView]?

  /// Each card can specify views to float at the bottom of the **card itself**
  /// (rather than over the map). They are pinned to the bottom of the card's
  /// visible area and clamped to the screen's safe area, so they stay visible
  /// at any card position — including when the card is collapsed or peeking and
  /// its content extends below the screen.
  ///
  /// - SeeAlso: `bottomMapToolBarItems`, to overlay on the bottom of the map.
  /// - SeeAlso: `floatingCardToolBarAlignment`, to place them along the edge.
  /// - warning: items are arranged horizontally
  public var floatingCardToolBarItems: [UIView]?

  /// How `floatingCardToolBarItems` are placed horizontally within the card.
  ///
  /// - `center` (default): centred as a group — suits a status pill.
  /// - `leading` / `trailing`: pinned to one edge — e.g. a trailing,
  ///   FAB-style primary action.
  /// - `fill`: stretched across the card's width — e.g. a full-width button.
  public enum FloatingCardToolBarAlignment {
    case leading, center, trailing, fill
  }

  /// Horizontal placement of `floatingCardToolBarItems` within the card.
  /// Defaults to `.center`.
  ///
  /// - SeeAlso: `floatingCardToolBarItems`
  public var floatingCardToolBarAlignment: FloatingCardToolBarAlignment = .center
  
  /// Secondary actions of the card, e.g., for sharing or adding a favourite,
  /// which the card controller can show in a vertical bar.
  ///
  /// On devices with a vertical bar, e.g., the iPhone Duo's outer display, and
  /// while the cards are in a system sheet, the top card's vertical bar
  /// actions show as icon-only buttons at the bottom of that bar, like Mail's.
  /// Otherwise they're not shown, so the card should then show them itself;
  /// `showsVerticalBarActions` says which applies.
  ///
  /// The actions' titles are used as the buttons' accessibility labels. To
  /// update a button, e.g., when toggling a favourite, set new actions.
  ///
  /// For a `TGPageCard`, the bar shows its own actions followed by those of
  /// the current page.
  public var verticalBarActions: [UIAction] = [] {
    didSet { controller?.updateVerticalBarItems() }
  }
  
  /// Whether the card controller shows the card's `verticalBarActions` in a
  /// vertical bar, while the card is on top. If so, the card shouldn't show
  /// them itself.
  ///
  /// Supports key-value observing, as this can change while the card is
  /// showing, e.g., when rotating the device.
  @objc public internal(set) dynamic var showsVerticalBarActions: Bool = false

  /// Builds the card's optional header which will be pinned to the top
  ///
  /// - SeeAlso: `TGPageCard`, which relies on this for its navigation.
  ///
  /// - Returns: Header view configured with the card's title content
  open func buildHeaderView() -> TGHeaderView? {
    return nil
  }
  
  /// Builds the card view to represent the card
  ///
  /// - Warning: Needs to be overriden by subclasses. Don't call `super`.
  ///     Don't call `didBuild`. No need to set `cardView` when done.
  ///
  /// - Returns: Card view configured with the content of this card
  open func buildCardView() -> TGCardView? {
    assertionFailure("Override this in subclasses, but don't call super to `TGCard`.")
    return nil
  }
  
  /// Called when the views have been built the first time
  ///
  /// Think of this as an equivalent of `UIViewController.viewDidLoad`
  ///
  /// - Parameters:
  ///   - cardView: The card view that got built
  ///   - headerView: The header view, typically used by `TGPageCard`.
  open func didBuild(cardView: TGCardView?, headerView: TGHeaderView?) {
    if title.isExtended, let cardView, let scrollView = cardView.contentScrollView {
      // Content starts right below the title, which it can then scroll under
      let isAtTop = scrollView.contentOffset.y <= 0.5 - scrollView.contentInset.top
      let inset = autoIgnoreContentInset ? 0 : cardView.headerHeight
      scrollView.contentInset.top = inset
      if isAtTop {
        scrollView.contentOffset.y = -inset
      }
    }
  }
  
  public var autoIgnoreContentInset: Bool = false {
    didSet {
      guard autoIgnoreContentInset != oldValue, title.isExtended, let cardView, let scrollView = cardView.contentScrollView else { return }
      
      scrollView.contentInset.top = autoIgnoreContentInset ? 0 : cardView.headerHeight
      scrollView.contentOffset.y = autoIgnoreContentInset ? 0 : cardView.headerHeight * -1
      cardView.showSeparator(true, offset: scrollView.contentOffset.y)
    }
  }
  
  /// How content looks where it scrolls under the title
  public enum TitleScrollEdgeStyle {
    /// Content disappears behind the title, with a dividing line along its
    /// bottom, like under a navigation bar
    case hard
    
    /// Content fades out under the title, like under a floating bar
    case soft
  }
  
  /// How content looks where it scrolls under the title, on iOS 26 and later
  public var titleScrollEdgeStyle: TitleScrollEdgeStyle = .hard {
    didSet { cardView?.updateScrollEdgeEffect() }
  }
  
  /// The card view. Gets set before `didBuild` is called
  weak var cardView: TGCardView?
  
  // MARK: - Managing Card Appearance
  
  public private(set) var viewIsVisible: Bool = false
  
  /// Each card can specify a style for the UI
  public var style: TGCardStyle = .default {
    didSet { cardView?.applyStyling(style) }
  }
  
  /// Called to copy styling to a given card
  ///
  /// - Parameter card: card from which styling is taken.
  open func copyStyling(to card: TGCard) {
    card.style = style
  }
  
  // MARK: - Managing Card Life Cycle
  
  open func willAdjustContentAlpha(_ value: CGFloat) {
  }
  
  open func shouldToggleSeparator(show: Bool, offset: CGFloat) -> Bool {
    return true
  }
  
  /// Called just before the card becomes visible
  ///
  /// Called when card gets pushed onto a card
  /// controller, or the controller itself becomes
  /// visible.
  ///
  /// - Parameter animated: If it'll be animated
  open func willAppear(animated: Bool) {
//    print("+. \(title) will appear")
    
    viewIsVisible = true
  }
  
  /// Called when the card became visible
  ///
  /// - seeAlso: Notes in `willAppear`
  ///
  /// - Parameter animated: If it was animated
  open func didAppear(animated: Bool) {
//    print("++ \(title) did appear")
  }
  
  /// Called just before the card disappears
  ///
  /// Called when card gets popped from a card
  /// controller, or the controller itself disappears.
  ///
  /// - Parameter animated: If it'll be animated
  open func willDisappear(animated: Bool) {
//    print("-. \(title) will disappear")
  }
  
  /// Called when the card disappared
  ///
  /// - seeAlso: Notes in `willDisappear`
  ///
  /// - Parameter animated: If it was animated
  open func didDisappear(animated: Bool) {
//    print("-- \(title) did disappear")
    viewIsVisible = false
  }
  
  /// Called when the card is the top card and the trait collection of the TGCardViewController change
  ///
  /// Get the current/new trait collection by calling `controller?.traitCollection`.
  ///
  /// - Parameter previousTraitCollection: Previous trait collection, if any
  open func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
  }
  
  /// Called when the card moved, potentially to a new position
  ///
  /// - Parameters:
  ///   - position: The card's new position (could be same as before)
  ///   - animated: Whether it was animated or not
  open func didMove(to position: TGCardPosition, animated: Bool) {
  }
}


// MARK: -

@MainActor
public protocol TGCardDelegate: AnyObject {
  /// Called whenever the map manager of the card is changing
  ///
  /// The old map manager is provided, the new map manager can
  /// be access via `card.mapManager`.
  ///
  /// - Parameters:
  ///   - old: Previous map manager, if any
  ///   - card: The card whose map manager changed
  func mapManagerDidChange(old: TGCompatibleMapManager?, for card: TGCard)

  
  /// Called whenever the content scroll view of the card is changing
  ///
  /// The old scroll view is provided, the new scroll view can
  /// be access via `card.contentScrollView`.
  ///
  /// - Parameters:
  ///   - old: Previous scroll view, if any
  ///   - card: The card whose scroll view changed
  func contentScrollViewDidChange(old: UIScrollView?, for card: TGCard)
}
