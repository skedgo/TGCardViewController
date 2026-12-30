//
//  CustomTitleTests.swift
//  TGCardViewControllerTests
//
//  Created by Claude Code on 30/12/2026.
//  Copyright © 2026 SkedGo Pty Ltd. All rights reserved.
//

import SwiftUI
import Testing
import UIKit

@testable import TGCardViewController

@MainActor
@Suite(.serialized)
struct CustomTitleTests {

  // MARK: - Scrolling under the title

  @Test func contentScrollsUnderCustomTitleOnIOS26() async throws {
    let controller = makeCardController(title: .custom(makeTitleView()))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    let scrollView = try #require(cardView.contentScrollView)
    let scrollTop = scrollView.convert(scrollView.bounds, to: cardView).minY
    #expect(cardView.headerHeight >= Self.titleHeight)

    if #available(iOS 26.0, *) {
      #expect(scrollTop < 1)
      #expect(abs(scrollView.contentInset.top - cardView.headerHeight) < 1)
      #expect(abs(scrollView.contentOffset.y + cardView.headerHeight) < 1)
    } else {
      #expect(abs(scrollTop - cardView.headerHeight) < 1)
      #expect(scrollView.contentInset.top == 0)
    }
  }

  /// Content shorter than the card fills the space below the title, without
  /// scrolling
  @Test func shortContentFillsSpaceBelowCustomTitle() async throws {
    guard #available(iOS 26.0, *) else { return }

    let controller = makeCardController(rootCard: TGPlainCard(
      title: .custom(makeTitleView()),
      contentView: UIView(),
      mapManager: TGMapManager(),
      initialPosition: .extended
    ))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let scrollView = try #require(controller.topCardView?.contentScrollView)
    let visibleHeight = scrollView.bounds.inset(by: scrollView.adjustedContentInset).height
    #expect(abs(scrollView.contentSize.height - visibleHeight) < 1)
  }

  /// The scroll indicator covers the content, so it starts where that does
  @Test(arguments: [TitleKind.standard, .uiKit, .swiftUI], [false, true])
  func scrollIndicatorStartsBelowTitle(kind: TitleKind, isPlain: Bool) async throws {
    // Before iOS 26, content only scrolls under a SwiftUI title
    if #unavailable(iOS 26.0), kind != .swiftUI { return }

    let card: TGCard
    if isPlain {
      card = TGPlainCard(title: makeTitle(kind), contentView: UIView(), mapManager: TGMapManager(), initialPosition: .extended)
    } else {
      card = TGTableCard(title: makeTitle(kind), mapManager: TGMapManager(), initialPosition: .peaking)
    }
    let controller = makeCardController(rootCard: card)
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    let scrollView = try #require(cardView.contentScrollView)
    #expect(cardView.headerHeight > 0)
    #expect(abs(scrollView.verticalScrollIndicatorInsets.top - scrollView.contentInset.top) < 1)
    #expect(abs(scrollView.verticalScrollIndicatorInsets.top - cardView.headerHeight) < 1)
  }

  // MARK: - Scroll edge effect

  @Test(arguments: [TitleKind.uiKit, .swiftUI])
  func customTitleGetsScrollEdgeEffect(kind: TitleKind) async throws {
    guard #available(iOS 26.0, *) else { return }

    let controller = makeCardController(title: makeTitle(kind))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    let scrollView = try #require(cardView.contentScrollView)
    let interactions = (cardView.titleViewPlaceholder?.interactions ?? [])
      .compactMap { $0 as? UIScrollEdgeElementContainerInteraction }
    #expect(interactions.count == 1)
    #expect(interactions.first?.scrollView === scrollView)
    #expect(scrollView.topEdgeEffect.style == .hard)
  }

  @Test(arguments: [TitleKind.uiKit, .swiftUI])
  func cardPicksSoftScrollEdge(kind: TitleKind) async throws {
    guard #available(iOS 26.0, *) else { return }

    let card = TGTableCard(title: makeTitle(kind), mapManager: TGMapManager(), initialPosition: .peaking)
    card.titleScrollEdgeStyle = .soft
    let controller = makeCardController(rootCard: card)
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let scrollView = try #require(controller.topCardView?.contentScrollView)
    #expect(scrollView.topEdgeEffect.style == .soft)

    card.titleScrollEdgeStyle = .hard
    #expect(scrollView.topEdgeEffect.style == .hard)
  }

  // MARK: - Helpers

  enum TitleKind {
    case standard
    case uiKit
    case swiftUI
  }

  private static let titleHeight: CGFloat = 60

  private func makeTitle(_ kind: TitleKind) -> TGCard.CardTitle {
    switch kind {
    case .standard: return .default("Title")
    case .uiKit: return .custom(makeTitleView())
    case .swiftUI: return .customView(Color.clear.frame(height: Self.titleHeight))
    }
  }

  private func makeTitleView() -> UIView {
    let view = UIView()
    view.heightAnchor.constraint(equalToConstant: Self.titleHeight).isActive = true
    return view
  }

  /// With embedded cards, as a sheet doesn't get onto the screen in tests,
  /// and so doesn't lay out by itself
  private func makeCardController(title: TGCard.CardTitle) -> TGCardViewController {
    makeCardController(rootCard: TGTableCard(
      title: title,
      mapManager: TGMapManager(),
      initialPosition: .peaking
    ))
  }

  private func makeCardController(rootCard: TGCard) -> TGCardViewController {
    let controller = TGCardViewController(nibName: "TGCardViewController", bundle: TGCardViewController.bundle)
    controller.presentationStyle = .embedded
    controller.rootCard = rootCard
    return controller
  }

  private func show(_ root: UIViewController) -> UIWindow {
    let window: UIWindow
    if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
      window = UIWindow(windowScene: scene)
    } else {
      window = UIWindow(frame: UIScreen.main.bounds)
    }
    window.rootViewController = root
    window.makeKeyAndVisible()
    window.layoutIfNeeded()
    return window
  }

  /// The initial cards get pushed on the first layout
  private func settle() async throws {
    try await Task.sleep(for: .milliseconds(750))
  }

}
