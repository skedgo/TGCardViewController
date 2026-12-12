//
//  PresentationStyleTests.swift
//  TGCardViewControllerTests
//
//  Created by Adrian Schoenig on 14/11/2026.
//  Copyright © 2026 SkedGo Pty Ltd. All rights reserved.
//

import Testing
import UIKit

@testable import TGCardViewController

@MainActor
@Suite(.serialized)
struct PresentationStyleTests {

  // MARK: - Choosing between sheet and embedded cards

  @Test func automaticWantsSystemSheetOnIOS27() {
    let controller = makeCardController()

    if #available(iOS 27.0, *) {
      #expect(controller.wantsSystemSheet)
    } else {
      #expect(!controller.wantsSystemSheet)
    }
  }

  @Test func embeddedNeverWantsSystemSheet() {
    let controller = makeCardController()
    controller.presentationStyle = .embedded

    #expect(!controller.wantsSystemSheet)
  }

  // MARK: - On screen

  @Test func automaticShowsCardsInSystemSheetOnIOS27() async throws {
    let controller = makeCardController()
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    if #available(iOS 27.0, *) {
      #expect(controller.usesSystemSheet)
      #expect(controller.presentedViewController != nil)
    } else {
      #expect(!controller.usesSystemSheet)
    }
  }

  /// The cards can't show while the controller is pushed, so they'd otherwise
  /// pop in at the end of that
  @Test func sheetRisesAfterAnimatedPush() async throws {
    guard #available(iOS 27.0, *) else { return }

    let (navigator, window) = try await showNavigator()
    defer { window.isHidden = true }

    let controller = makeCardController()
    navigator.pushViewController(controller, animated: true)

    #expect(try await sheetHost(of: controller).risesIntoPlace)
  }

  /// As when the controller is the map of a screen that has more to it
  @Test func sheetRisesAfterAnimatedPushOfContainer() async throws {
    guard #available(iOS 27.0, *) else { return }

    let (navigator, window) = try await showNavigator()
    defer { window.isHidden = true }

    let controller = makeCardController()
    navigator.pushViewController(contain(controller), animated: true)

    #expect(try await sheetHost(of: controller).risesIntoPlace)
  }

  @Test func sheetShowsAtOnceWithoutAnimation() async throws {
    guard #available(iOS 27.0, *) else { return }

    let (navigator, window) = try await showNavigator()
    defer { window.isHidden = true }

    let controller = makeCardController()
    navigator.pushViewController(controller, animated: false)

    #expect(try await !sheetHost(of: controller).risesIntoPlace)
  }

  /// The cards were there before, so they're back at once, rather than rising
  /// again whenever a screen that got pushed over them goes away
  @Test func sheetShowsAtOnceWhenBack() async throws {
    guard #available(iOS 27.0, *) else { return }

    let (navigator, window) = try await showNavigator()
    defer { window.isHidden = true }

    let controller = makeCardController()
    navigator.pushViewController(controller, animated: true)
    _ = try await sheetHost(of: controller)

    // Asked directly, as nothing can be pushed over a sheet here
    #expect(!controller.sheetRisesIntoPlace(animated: true))
  }

  @Test func embeddedShowsCardsInOwnViewInsideTab() async throws {
    let controller = makeCardController()
    controller.presentationStyle = .embedded
    let tabs = UITabBarController()
    tabs.viewControllers = [controller, UIViewController()]
    let window = show(tabs)
    defer { window.isHidden = true }
    try await settle()

    // Nothing is presented, as that would cover the tab bar
    #expect(!controller.usesSystemSheet)
    #expect(controller.presentedViewController == nil)
    #expect(tabs.presentedViewController == nil)

    // The cards are visible, in the controller's own view
    #expect(controller.cardWrapperContent.isDescendant(of: controller.view))
    #expect(controller.cardWrapperShadow.alpha == 1)
    #expect(!controller.cardWrapperShadow.isHidden)
  }

  @Test func embeddedCollapsedCardKeepsTitleAboveTabBar() async throws {
    let controller = makeCardController()
    controller.presentationStyle = .embedded
    let tabs = UITabBarController()
    tabs.viewControllers = [controller, UIViewController()]
    let window = show(tabs)
    defer { window.isHidden = true }
    try await settle()

    #expect(controller.cardPosition == .collapsed)

    let cardView = try #require(controller.topCardView)
    let titleHeight = cardView.headerHeight(for: .collapsed)
    #expect(titleHeight > 0)

    let cardTop = controller.cardWrapperShadow.convert(controller.cardWrapperShadow.bounds, to: window).minY
    let tabBarTop = tabs.tabBar.convert(tabs.tabBar.bounds, to: window).minY
    #expect(tabBarTop < window.bounds.height)
    #expect(cardTop + titleHeight <= tabBarTop + 0.5)
  }

  /// An iPad keeps its size classes when rotating, so only the size changes
  @Test func embeddedCardKeepsPositionWhenViewResizes() async throws {
    let controller = makeCardController(initialPosition: .peaking)
    controller.presentationStyle = .embedded
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    #expect(controller.cardPosition == .peaking)
    let yBefore = controller.cardWrapperDesiredTopConstraint.constant

    window.frame.size.height -= 300
    window.layoutIfNeeded()
    try await settle()

    let y = controller.cardWrapperDesiredTopConstraint.constant
    #expect(y < yBefore)
    #expect(abs(y - controller.cardLocation(forDesired: .peaking, direction: .up).y) < 0.5)
    #expect(controller.cardPosition == .peaking)
  }

  // MARK: - Helpers

  private func makeCardController(initialPosition: TGCardPosition = .collapsed) -> TGCardViewController {
    let controller = TGCardViewController(nibName: "TGCardViewController", bundle: TGCardViewController.bundle)
    controller.rootCard = TGPlainCard(
      title: "Title",
      subtitle: "Subtitle",
      contentView: UIView(),
      mapManager: TGMapManager(),
      initialPosition: initialPosition
    )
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

  private func showNavigator() async throws -> (UINavigationController, UIWindow) {
    let navigator = UINavigationController(rootViewController: UIViewController())
    let window = show(navigator)
    try await settle()
    return (navigator, window)
  }

  private func contain(_ child: UIViewController) -> UIViewController {
    let container = UIViewController()
    container.addChild(child)
    child.view.frame = container.view.bounds
    child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    container.view.addSubview(child.view)
    child.didMove(toParent: container)
    return container
  }

  /// The sheet with the cards, as soon as the controller presents it
  private func sheetHost(of controller: TGCardViewController) async throws -> TGSheetHostViewController {
    for _ in 0..<300 where controller.sheetHost == nil {
      try await Task.sleep(for: .milliseconds(10))
    }
    return try #require(controller.sheetHost)
  }

  /// The initial cards get pushed on the first layout, and a sheet only gets
  /// presented once the controller appeared
  private func settle() async throws {
    try await Task.sleep(for: .milliseconds(750))
  }

}
