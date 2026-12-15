//
//  MapToolBarAxisTests.swift
//  TGCardViewControllerTests
//

import Testing
import UIKit

@testable import TGCardViewController

@MainActor
@Suite(.serialized)
struct MapToolBarAxisTests {

  @Test func bottomToolBarIsHorizontalByDefault() async throws {
    let (controller, buttons) = makeCardController()
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    #expect(controller.bottomFloatingView.axis == .horizontal)
    let frames = buttons.map { $0.convert($0.bounds, to: controller.view) }
    #expect(frames[1].minX >= frames[0].maxX)
  }

  @Test func bottomToolBarStacksVerticallyWhenAsked() async throws {
    let (controller, buttons) = makeCardController()
    controller.bottomMapToolBarAxis = .vertical
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    #expect(controller.bottomFloatingView.axis == .vertical)
    let frames = buttons.map { $0.convert($0.bounds, to: controller.view) }
    #expect(frames[1].minY >= frames[0].maxY)
    #expect(abs(frames[1].midX - frames[0].midX) < 1)
    // Only as wide as a single item
    #expect(controller.bottomFloatingViewWrapper.bounds.width < 60)
  }

  @Test func bottomToolBarRestacksWhenChangedOnScreen() async throws {
    let (controller, buttons) = makeCardController()
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    controller.bottomMapToolBarAxis = .vertical
    controller.view.layoutIfNeeded()

    let frames = buttons.map { $0.convert($0.bounds, to: controller.view) }
    #expect(frames[1].minY >= frames[0].maxY)
  }

  /// As on an iPad, which has a bottom safe area inset but none on the side
  @Test func bottomToolBarKeepsClearOfEdgesBesideCard() async throws {
    let (controller, _) = makeCardController()
    controller.mode = .sidebar
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let insets = controller.view.safeAreaInsets
    let frame = controller.bottomFloatingViewWrapper.convert(controller.bottomFloatingViewWrapper.bounds, to: controller.view)
    #expect(controller.view.bounds.maxX - frame.maxX >= max(insets.right, 8))
    #expect(controller.view.bounds.maxY - frame.maxY >= max(insets.bottom, 8))
  }

  // MARK: - Helpers

  private func makeCardController() -> (TGCardViewController, [UIButton]) {
    let controller = TGCardViewController(nibName: "TGCardViewController", bundle: TGCardViewController.bundle)
    // Just the card's own items
    controller.showDefaultButtons = false
    let card = TGPlainCard(
      title: "Title",
      subtitle: "Subtitle",
      contentView: UIView(),
      mapManager: TGMapManager(),
      initialPosition: .collapsed
    )
    let buttons = (0..<2).map { _ in
      let button = UIButton(type: .system)
      button.widthAnchor.constraint(equalToConstant: 44).isActive = true
      button.heightAnchor.constraint(equalToConstant: 44).isActive = true
      return button
    }
    card.bottomMapToolBarItems = buttons
    controller.rootCard = card
    return (controller, buttons)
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
