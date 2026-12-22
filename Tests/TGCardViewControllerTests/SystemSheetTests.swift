//
//  SystemSheetTests.swift
//  TGCardViewControllerTests
//
//  Created by Claude Code on 15/12/2026.
//  Copyright © 2026 SkedGo Pty Ltd. All rights reserved.
//

import Testing
import UIKit

@testable import TGCardViewController

@MainActor
@Suite(.serialized)
struct SystemSheetTests {

  // MARK: - Page cards

  /// The sheet's collapsed detent comes from the same header height, but the sheet
  /// doesn't get onto the screen in tests
  @Test func collapsedPageCardFollowsCurrentPageTitle() async throws {
    let pageCard = makePageCard(initialPosition: .collapsed)
    let controller = makeCardController(rootCard: pageCard)
    controller.presentationStyle = .embedded
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let pageView = try #require(controller.topCardView as? TGPageCardView)
    let first = pageView.cardViews[0].headerHeight(for: .collapsed)
    let second = pageView.cardViews[1].headerHeight(for: .collapsed)
    #expect(second > first + 1)
    #expect(abs(controller.cardWrapperMinOverlapTopConstraint.constant - first) < 1)

    // Scrolling doesn't animate without a window scene, so it doesn't tell the card
    pageView.move(to: 1, animated: false)
    pageCard.didChangeCurrentPage(to: 1, animated: false)

    #expect(abs(controller.cardWrapperMinOverlapTopConstraint.constant - second) < 1)
  }

  // MARK: - Map

  /// A collapsed sheet only shows the card's title, so it's shorter than the card's header
  @Test func mapReachesCollapsedSheet() async throws {
    guard #available(iOS 27.0, *) else { return }

    let card = TGPlainCard(title: "Title", subtitle: "Subtitle", contentView: UIView(), mapManager: TGMapManager(), initialPosition: .collapsed)
    let controller = makeCardController(rootCard: card)
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()
    #expect(controller.usesSystemSheet)

    let header = try #require(controller.topCardView).headerHeight(for: .collapsed)
    let sheetHeight = header - 20
    let maxHeight = controller.view.bounds.height - controller.view.safeAreaInsets.bottom - controller.headerView.frame.maxY
    let insets = controller.updateCardPosition(y: maxHeight - sheetHeight)

    #expect(abs(insets.bottom - sheetHeight) < 1)
  }

  /// A sheet beside the map, as on an iPad, leaves the map the rest of the width
  @Test func mapClearsSheetBesideIt() async throws {
    guard #available(iOS 27.0, *) else { return }

    let controller = SheetBesideMapController(nibName: "TGCardViewController", bundle: TGCardViewController.bundle)
    controller.rootCard = TGPlainCard(title: "Title", contentView: UIView(), mapManager: TGMapManager(), initialPosition: .peaking)
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()
    #expect(controller.usesSystemSheet)

    // The sheet doesn't get onto the screen in tests, so doesn't have a frame itself
    controller.besideFrame = CGRect(x: 16, y: 80, width: 320, height: 600)
    let padding = controller.mapEdgePadding(for: .peaking)
    #expect(padding.left == 336)
    #expect(padding.bottom == 0)
  }

  /// A collapsed sheet beside the map only covers its bottom corner, so the map takes the
  /// whole width above it
  @Test func mapSpansCollapsedSheetBesideIt() async throws {
    guard #available(iOS 27.0, *) else { return }

    let controller = SheetBesideMapController(nibName: "TGCardViewController", bundle: TGCardViewController.bundle)
    controller.rootCard = TGPlainCard(title: "Title", contentView: UIView(), mapManager: TGMapManager(), initialPosition: .collapsed)
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()
    #expect(controller.usesSystemSheet)

    // The sheet doesn't get onto the screen in tests, so doesn't have a frame or detents itself
    controller.sheetDetentValues = [.collapsed: 84, .peaking: 400, .extended: 700]
    let bottom = controller.view.bounds.maxY
    controller.besideFrame = CGRect(x: 16, y: bottom - 100, width: 320, height: 84)
    let padding = controller.mapEdgePadding(for: .collapsed)
    #expect(padding.left == 0)
    #expect(padding.bottom == 100)

    // Dragged up, but not let go yet, so the map doesn't squeeze in above it
    controller.besideFrame = CGRect(x: 16, y: bottom - 416, width: 320, height: 400)
    #expect(controller.mapEdgePadding(for: .collapsed) == padding)
  }

  /// When a sheet moves to another height, UIKit first lays out its content, and
  /// only then moves and scales the sheet to float above the bottom edge
  @Test func mapFollowsSheetThatMovesAfterItsLayout() async throws {
    let controller = makeCardController(rootCard: TGPlainCard(title: "Title", contentView: UIView(), mapManager: TGMapManager(), initialPosition: .peaking))
    controller.presentationStyle = .embedded
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    // The sheet doesn't get onto the screen in tests, so put a stand-in there
    let host = TGSheetHostViewController(cardController: controller, risesIntoPlace: false)
    let sheet = UIView(frame: window.bounds.divided(atDistance: 400, from: .maxYEdge).slice)
    host.view.frame = sheet.bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    sheet.addSubview(host.view)
    window.addSubview(sheet)
    controller.sheetHost = host
    sheet.layoutIfNeeded()

    UIView.animate(withDuration: 0.3) {
      sheet.frame = window.bounds.divided(atDistance: 100, from: .maxYEdge).slice
      sheet.layoutIfNeeded()
      sheet.transform = CGAffineTransform(translationX: 0, y: -20)
    }
    try await settle()

    let sheetTop = host.view.convert(host.view.bounds, to: controller.view).minY
    let mapBottom = controller.cardWrapperDesiredTopConstraint.constant + controller.headerView.frame.maxY
    #expect(abs(mapBottom - sheetTop) < 1)
  }

  // MARK: - Floating card toolbar

  /// A collapsed sheet only has room for the card's title, which the items would cover
  @Test func floatingCardItemsFadeWithSheetContent() async throws {
    guard #available(iOS 27.0, *) else { return }

    let card = TGPlainCard(title: "Title", contentView: UIView(), mapManager: TGMapManager(), initialPosition: .peaking)
    card.floatingCardToolBarItems = [UIButton(configuration: .filled())]
    let controller = makeCardController(rootCard: card)
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()
    #expect(controller.usesSystemSheet)

    // The sheet doesn't get onto the screen in tests, so doesn't resolve its detents itself
    controller.sheetDetentValues = [.collapsed: 80, .peaking: 400, .extended: 700]
    let bottom = controller.view.bounds.height
    let collapsedTop = bottom - (controller.sheetHeight(for: .collapsed) ?? 0)
    let peakingTop = bottom - (controller.sheetHeight(for: .peaking) ?? 0)

    controller.fadeCardContent(forSheetTop: collapsedTop)
    #expect(controller.cardFloatingView.alpha < 0.01)
    #expect(!controller.cardFloatingView.isUserInteractionEnabled)

    controller.fadeCardContent(forSheetTop: peakingTop)
    #expect(controller.cardFloatingView.alpha > 0.99)
    #expect(controller.cardFloatingView.isUserInteractionEnabled)
  }

  // MARK: - Appearance

  /// The sheet's glass takes its style from the presentation, not from what it presents
  @Test func sheetFollowsControllerStyle() async throws {
    guard #available(iOS 27.0, *) else { return }

    let controller = makeCardController(rootCard: TGPlainCard(title: "Title", contentView: UIView(), mapManager: TGMapManager()))
    controller.loadViewIfNeeded()
    controller.overrideUserInterfaceStyle = .dark
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let sheet = try #require(controller.sheetHost?.presentationController)
    #expect(sheet.traitOverrides.contains(UITraitUserInterfaceStyle.self))
    #expect(sheet.traitOverrides.userInterfaceStyle == .dark)
  }

  // MARK: - Helpers

  private final class SheetBesideMapController: TGCardViewController {
    var besideFrame: CGRect?
    override var sheetFrameBesideMap: CGRect? { besideFrame }
  }

  /// A one-line title, then a two-line title with a subtitle, which makes it
  /// taller than the close button, too
  private func makePageCard(initialPosition: TGCardPosition) -> TGPageCard {
    let cards = [
      TGPlainCard(title: "One line", contentView: UIView(), mapManager: TGMapManager()),
      TGPlainCard(title: "Two\nlines", subtitle: "With a subtitle", contentView: UIView(), mapManager: TGMapManager()),
    ]
    return TGPageCard(cards: cards, includeHeader: false, initialPosition: initialPosition)
  }

  private func makeCardController(rootCard: TGCard) -> TGCardViewController {
    let controller = TGCardViewController(nibName: "TGCardViewController", bundle: TGCardViewController.bundle)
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

  /// The initial cards get pushed on the first layout, and a sheet only gets
  /// presented once the controller appeared
  private func settle() async throws {
    try await Task.sleep(for: .milliseconds(750))
  }

}
