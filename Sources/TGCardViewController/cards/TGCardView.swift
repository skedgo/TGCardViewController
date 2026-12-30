//
//  TGCardView.swift
//  TGCardViewController
//
//  Created by Adrian Schoenig on 9/3/17.
//  Copyright © 2017 SkedGo Pty Ltd. All rights reserved.
//

import SwiftUI
import UIKit

public protocol TGInteractiveCardTitle: UIView {
  
  /// This method returns frames that cover the interactive areas of a card title in a
  /// `TGCardView`. If the card title does not contain interactive components, this
  /// method should return an empty array.
  ///
  /// - Parameter cardView: The parent view that contains the card title. This
  /// is typically a subclass of `TGCardView`
  func interactiveFrames(relativeTo cardView: TGCardView) -> [CGRect]
  
}

public protocol TGPreferrableView {
  var preferredView: UIView? { get }
}

/// The view for the card itself.
///
/// Cannot be subclassed, by usually used to programatically update the
/// title/subtitle of the card or to get access to the card's table view or
/// collection view - by checking if an instance of this class is a
/// `TGScrollCardView` instance.
public class TGCardView: TGCornerView, TGPreferrableView {
  
  /// Each card view needs a grab handle, which the controller
  /// might hide and show.
  /// - Note: If you apply any logic to this, don't use this but `grabHandles`
  @IBOutlet weak var grabHandle: TGGrabHandleView?
  
  @IBOutlet weak var titleViewPlaceholder: UIView?
  
  /// This is the line separating the header and content parts of a
  /// card view.
  @IBOutlet weak var contentSeparator: UIView?
  
  /// Each card view needs a scroll view where the main content of the
  /// card goes. The card controller need access to it, in order to
  /// handling dragging the card up and down.
  @IBOutlet weak var contentScrollView: UIScrollView? {
    didSet {
      contentScrollViewObservation = contentScrollView?
        .observe(\UIScrollView.contentOffset) { [weak self] scrollView, _ in
          self?.updateScrollEdgeEffectVisibility()
          guard scrollView.isScrollEnabled else { return }
          let scrollOffset = scrollView.contentOffset.y
          
          // What is this you ask? This deals with dragging down the card by
          // the content of the scroll view. This is achieved by setting a
          // transform in `TGCardViewController`. Technially, you'd want to
          // subtract the transform.ty from the scroll offset, however the
          // transform lags behind the offset by a few frames. So we simplify
          // this to just treat it as 0 offset if there's a transform as you
          // drag down, which pins the scroll view effectively to a "visual"
          // offset of 0.
          let actualOffset = scrollView.transform.ty < 0 ? 0 : scrollOffset
          self?.showSeparator(actualOffset > 0, offset: actualOffset)
      }
      updateScrollEdgeEffect()
    }
  }
  
  weak var titleView: UIView?
  
  weak var customDismissButton: UIButton?
  
  private var titleHost: UIHostingController<AnyView>?
  
  /// How much of the title shows when collapsed, if the card says so
  private var titleCollapsedHeight: CGFloat?
  
  /// Where the header ended as of the last layout
  private var laidOutHeaderHeight: CGFloat?
  
  private var contentScrollViewObservation: NSKeyValueObservation?
  
  var grabHandles: [TGGrabHandleView] {
    [grabHandle].compactMap { $0 }
  }
  
  /// The height of the header part of the view, i.e., everything
  /// up to where `contentScrollView` starts.
  ///
  /// - Warning: Might not be accurate if the view hasn't been layed out.
  var headerHeight: CGFloat {
    guard let separator = contentSeparator else { return 0 }
    return separator.frame.maxY
  }
  
  /// The preferred view to select using VoiceOver or similar technologies
  /// when this card appears.
  public var preferredView: UIView? {
    (titleView as? TGPreferrableView)?.preferredView ?? titleView ?? self
  }
  
  override public func awakeFromNib() {
    super.awakeFromNib()
    
    contentSeparator?.isHidden = true
    contentSeparator?.backgroundColor = .opaqueSeparator
  }
  
  override public func didMoveToWindow() {
    super.didMoveToWindow()
    
    // In a system sheet, cards span the sheet's full width, so that the
    // backgrounds of their contents and their scroll indicators can extend
    // under a vertical bar. The title and content then stay in the safe area,
    // as do the contents of the cells.
    let isInSheet = sequence(first: self as UIView, next: \.superview)
      .contains { $0.next is TGSheetHostViewController }
    keepsContentInSafeArea = isInSheet
  }
  
  // MARK: - Header height
  
  override public func layoutSubviews() {
    super.layoutSubviews()
    
    // A title can change its height by itself, e.g., a SwiftUI title that
    // got another line of text
    guard let separator = contentSeparator else { return }
    let height = separator.frame.maxY
    let previous = laidOutHeaderHeight
    // Before telling the controller, which can lay this out again
    laidOutHeaderHeight = height
    let didChange = previous.map { abs(height - $0) > 0.5 } ?? true
    guard didChange else { return }

    if let card = owningCard, card.title.isExtended, !card.autoIgnoreContentInset, let scrollView = contentScrollView,
       abs(scrollView.contentInset.top - height) > 0.5 {
      // Content starts right below the title, and when it's scrolled to its
      // top, it stays there as the title changes height
      let isAtTop = previous == nil || scrollView.contentOffset.y <= 0.5 - scrollView.contentInset.top
      scrollView.contentInset.top = height
      if isAtTop {
        scrollView.contentOffset.y = -height
      }
    }

    guard previous != nil else { return }
    owningCard?.controller?.cardViewDidChangeHeaderHeight(self)
  }
  
  // MARK: - Safe area
  
  /// Whether the title and content stay within the horizontal safe area,
  /// rather than spanning the card's full width
  private(set) var keepsContentInSafeArea = false {
    didSet {
      guard keepsContentInSafeArea != oldValue else { return }
      updateSafeAreaConstraints()
    }
  }
  
  /// Called when `keepsContentInSafeArea` changes; subclasses with more content
  /// to keep in the safe area override this and call `super`
  func updateSafeAreaConstraints() {
    updateTitleSafeAreaConstraints()
  }
  
  private var titleEdgeConstraints: [NSLayoutConstraint] = []
  private var titleSafeAreaConstraints: [NSLayoutConstraint] = []
  
  private func updateTitleSafeAreaConstraints() {
    guard let placeholder = titleViewPlaceholder, placeholder.superview === self else { return }
    
    if titleEdgeConstraints.isEmpty {
      let horizontal: [NSLayoutConstraint.Attribute] = [.leading, .trailing, .left, .right]
      titleEdgeConstraints = constraints.filter {
        ($0.firstItem === placeholder && $0.secondItem === self && horizontal.contains($0.firstAttribute))
        || ($0.secondItem === placeholder && $0.firstItem === self && horizontal.contains($0.secondAttribute))
      }
      titleSafeAreaConstraints = [
        placeholder.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor),
        safeAreaLayoutGuide.trailingAnchor.constraint(equalTo: placeholder.trailingAnchor),
      ]
    }
    
    if keepsContentInSafeArea {
      NSLayoutConstraint.deactivate(titleEdgeConstraints)
      NSLayoutConstraint.activate(titleSafeAreaConstraints)
    } else {
      NSLayoutConstraint.deactivate(titleSafeAreaConstraints)
      NSLayoutConstraint.activate(titleEdgeConstraints)
    }
  }
  
  // MARK: - Content Configuration
  
  /// Updates the title and subtitle, when the `.default` title was used.
  ///
  /// Does nothing when something other than the `.default` title configuration
  /// was used, or when currently presented in a pager.
  ///
  /// - Parameters:
  ///   - title: New title
  ///   - subtitle: New subtitle (optional)
  public func updateDefaultTitle(title: String, subtitle: String?) {
    guard let defaultView = titleView as? TGCardDefaultTitleView else { return }    
    defaultView.update(title: title, subtitle: subtitle, style: owningCard?.style ?? .default)
  }
  
  func updateDismissButton(show: Bool, isSpringLoaded: Bool) {
    dismissButton?.isHidden = !show
    dismissButton?.isSpringLoaded = isSpringLoaded
  }
  
  weak var owningCard: TGCard?
  
  public override var canBecomeFirstResponder: Bool { true }
  
  public override var next: UIResponder? { owningCard }
  
  func configure(with card: TGCard) {
    self.owningCard = card
    
    if let placeholder = titleViewPlaceholder {
      let titleView: UIView
      switch card.title {
      case .default(let title, let subtitle, let accessoryView):
        let defaultTitleView = TGCardDefaultTitleView.newInstance()
        defaultTitleView.prepare(title: title, subtitle: subtitle, style: card.style)
        defaultTitleView.accessoryView = accessoryView
        titleView = defaultTitleView
        
      case .custom(let view, let button):
        titleView = view
        customDismissButton = button
        
      case .customView(let view, let collapsedHeight):
        let titleHost = UIHostingController(rootView: AnyView(view))
        // Otherwise the title keeps the height of its first content
        titleHost.sizingOptions = .intrinsicContentSize
        self.titleHost = titleHost
        titleCollapsedHeight = collapsedHeight
        titleHost.view.backgroundColor = .clear
        titleView = titleHost.view

      case .none:
        let emptyView = UIView()
        emptyView.heightAnchor.constraint(equalToConstant: 0).isActive = true
        titleView = emptyView
      }
      
      placeholder.addSubview(titleView)
      titleView.snap(to: placeholder)
      
      self.titleView = titleView
    }
    
    updateScrollEdgeEffect()
    
    // Apply custom styling
    applyStyling(card.style)
  }
  
  // MARK: - Title View Configuration
  
  var dismissButton: UIButton? {
    if let dismissButton = customDismissButton {
      return dismissButton
    } else if let defaultTitleView = titleViewPlaceholder?.subviews.first as? TGCardDefaultTitleView {
      return defaultTitleView.dismissButton
    } else {
      return nil
    }
  }
  
  func interactiveTitleContains(_ point: CGPoint) -> Bool {
    guard
      let titlePlaceholder = titleViewPlaceholder,
      let interactiveTitle = titlePlaceholder.subviews.first as? TGInteractiveCardTitle
      else { return false }
    
    let frames = interactiveTitle.interactiveFrames(relativeTo: self)
    return frames.contains { $0.contains(point) }
  }
  
  func headerHeight(for position: TGCardPosition) -> CGFloat {
    if let contentSeparator {
      return contentSeparator.frame.maxY
    }
    
    guard let scrollView = contentScrollView else {
      return 0
    }
    
    switch position {
    case .collapsed:
      var frame: CGRect
      
      if let titlePlaceholder = titleViewPlaceholder,
        let defaultTitleView = titlePlaceholder.subviews.first as? TGCardDefaultTitleView,
        let accessoryPlaceholder = defaultTitleView.accessoryViewContainer,
        let accessory = accessoryPlaceholder.subviews.first {
        // The frame of the accessory view in the coordinate system
        // of card view itself
        frame = accessoryPlaceholder.convert(accessory.frame, to: self)
      } else {
        // The frame of the scroll view in the coordinate system of
        // card view itself. Note, the scroll view may be embedded
        // inside another view, so we check for its superview here.
        frame = scrollView.superview?.convert(scrollView.frame, to: self) ?? scrollView.frame
      }
      
      if let handle = grabHandle {
        // If we have a grab handle, need to account for whether its hidden. If
        // its hideen, its space in the card view is reduced to 0.
        return handle.isHidden ? frame.minY - handle.frame.height : frame.minY
      } else {
        return frame.minY
      }
      
    default:
      return scrollView.superview?.convert(scrollView.frame, to: self).minY ?? scrollView.frame.minY
    }
  }
  
  /// The height of the card when collapsed in a system sheet: down to the end
  /// of the title's content, plus as much space as there is above it, where
  /// the sheet shows its grabber.
  ///
  /// Unless the card says how much of its title to show, this looks at what
  /// the title draws, rather than at its bounds, as title views can have
  /// different margins at their top and bottom, e.g., to sit close to a grab
  /// handle, or to leave room before the content.
  func sheetCollapsedHeight() -> CGFloat {
    let header = headerHeight(for: .collapsed)
    guard let titleView else { return header }
    
    var content: CGRect
    if let titleCollapsedHeight {
      content = titleView.convert(titleView.bounds, to: self)
      content.size.height = titleCollapsedHeight
    } else {
      content = Self.drawnFrame(of: titleView, in: self)
    }
    guard
      !content.isNull,
      content.minY >= 0,
      content.maxY <= header + 0.5
    else { return header }
    
    return content.maxY + content.minY
  }
  
  /// The frame of what a view and its subviews draw, ignoring empty space
  /// of container views
  private static func drawnFrame(of view: UIView, in target: UIView) -> CGRect {
    guard !view.isHidden, view.alpha > 0.01, !view.bounds.isEmpty else { return .null }
    
    let drawsItself: Bool
    switch view {
    case let label as UILabel:
      drawsItself = !(label.text ?? "").isEmpty || label.attributedText.map { $0.length > 0 } ?? false
    case let imageView as UIImageView:
      drawsItself = imageView.image != nil
    case is UIControl:
      drawsItself = true
    default:
      drawsItself = (view.backgroundColor.map { $0.cgColor.alpha > 0 } ?? false)
        || view.layer.borderWidth > 0
    }
    if drawsItself {
      return view.convert(view.bounds, to: target)
    }
    
    return view.subviews.reduce(CGRect.null) {
      $0.union(drawnFrame(of: $1, in: target))
    }
  }
  
  // MARK: - Scroll edge effect
  
  private var scrollEdgeInteraction: UIInteraction?
  
  /// Lets content that scrolls under the title disappear behind it, by default
  /// with a hard edge along the bottom of the title, like under a sheet's
  /// navigation bar with a hard scroll edge effect
  func updateScrollEdgeEffect() {
    guard #available(iOS 26.0, visionOS 26.0, *) else { return }
    
    let scrollView = (owningCard?.title.usesScrollEdgeEffect ?? false) ? contentScrollView : nil
    guard let placeholder = titleViewPlaceholder, let scrollView else {
      if let scrollEdgeInteraction {
        scrollEdgeInteraction.view?.removeInteraction(scrollEdgeInteraction)
        self.scrollEdgeInteraction = nil
      }
      return
    }
    
    let interaction = (scrollEdgeInteraction as? UIScrollEdgeElementContainerInteraction) ?? {
      let interaction = UIScrollEdgeElementContainerInteraction()
      interaction.edge = .top
      placeholder.addInteraction(interaction)
      scrollEdgeInteraction = interaction
      return interaction
    }()
    interaction.scrollView = scrollView
    switch owningCard?.titleScrollEdgeStyle ?? .hard {
    case .hard: scrollView.topEdgeEffect.style = .hard
    case .soft: scrollView.topEdgeEffect.style = .soft
    }
    updateScrollEdgeEffectVisibility()
  }

  /// Shows the scroll edge effect only once content scrolls under the title,
  /// so that the title sits on the card's own background while at the top
  private func updateScrollEdgeEffectVisibility() {
    guard #available(iOS 26.0, visionOS 26.0, *), scrollEdgeInteraction != nil, let scrollView = contentScrollView else { return }

    let isScrolled = scrollView.contentOffset.y > 0.5 - scrollView.adjustedContentInset.top
    if scrollView.topEdgeEffect.isHidden == isScrolled {
      scrollView.topEdgeEffect.isHidden = !isScrolled
    }
  }
  
  // MARK: - Managing Appearance
  
  func applyStyling(_ style: TGCardStyle) {
    grabHandles.forEach { $0.handleColor = style.grabHandleColor }
    
    #if targetEnvironment(macCatalyst)
    backgroundColor = .clear
    #else
    backgroundColor = style.backgroundColor
    #endif
  }
  
  // MARK: - Content view configuration
  
  private var forceHideSeparator = false
  
  func setSeparatorVisibility(forceHidden: Bool) {
    forceHideSeparator = forceHidden
    // Trigger separator update with current scroll state
    if let contentScrollView = contentScrollView {
      let actualOffset = contentScrollView.transform.ty < 0 ? 0 : contentScrollView.contentOffset.y
      showSeparator(actualOffset > 0, offset: actualOffset)
    }
  }
  
  func showSeparator(_ show: Bool, offset: CGFloat) {
    if let owningCard, owningCard.shouldToggleSeparator(show: show, offset: offset) {
      // With the scroll edge effect, content fades out under the title instead
      contentSeparator?.isHidden = forceHideSeparator || owningCard.title.usesScrollEdgeEffect ? true : !show
      
    } else if let owningCard, owningCard.title.isExtended, owningCard.autoIgnoreContentInset, let contentScrollView, contentScrollView.isDecelerating, offset < 0 {
      // This handles the case where you fling the content down further than the
      // top. It looks wierd if this would then scroll or bounce into negative
      // space, so we just stop apruptly at 0.
      // We consider `.isDecelerating` to let you do this while actively
      // dragging, to not stop that gesture, as that would brea, dragging the
      // card down by the scroll view, when you start with a scroll.
      contentScrollView.contentOffset.y = 0
    }
  }
  
  func allowContentScrolling(_ allowScrolling: Bool) {
    contentScrollView?.isScrollEnabled = allowScrolling
    
    // Disabling this seems to scroll weirdly enough; so if we want to
    // ignore the content inset; let's just pin it to th top.
    if !allowScrolling, owningCard?.autoIgnoreContentInset == true {
      contentScrollView?.contentOffset.y = 0
    }
  }
  
  func adjustContentAlpha(to value: CGFloat) {
    owningCard?.willAdjustContentAlpha(value)
    
    contentScrollView?.alpha = value
  }
  
}
