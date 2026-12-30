//
//  SwiftUITitleTests.swift
//  TGCardViewControllerTests
//
//  Created by Adrian Schoenig on 12/12/2026.
//  Copyright © 2026 SkedGo Pty Ltd. All rights reserved.
//

import SwiftUI
import Testing
import UIKit

@testable import TGCardViewController

@MainActor
@Suite(.serialized)
struct SwiftUITitleTests {

  // MARK: - Header follows the title

  @Test func headerGrowsWithTitle() async throws {
    let model = TitleModel()
    let controller = makeCardController(title: .customView(Title(model: model)))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    let before = cardView.headerHeight
    #expect(before >= Title.rowHeight)

    model.rows = 3
    try await settle()

    #expect(abs(cardView.headerHeight - (before + 2 * Title.rowHeight)) < 1)
  }

  @Test func contentStartsBelowGrownTitle() async throws {
    let model = TitleModel()
    let controller = makeCardController(title: .customView(Title(model: model)))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    let before = cardView.headerHeight

    model.rows = 3
    try await settle()

    let scrollView = try #require(cardView.contentScrollView)
    #expect(cardView.headerHeight > before)
    #expect(abs(scrollView.contentInset.top - cardView.headerHeight) < 1)
    #expect(abs(scrollView.contentOffset.y + cardView.headerHeight) < 1)
    #expect(abs(scrollView.verticalScrollIndicatorInsets.top - cardView.headerHeight) < 1)
  }

  // MARK: - Short content

  /// However tall the title is, content shorter than the card fills the space
  /// below it, without scrolling
  @Test(arguments: [1, 5])
  func shortContentFillsSpaceBelowTitle(rows: Int) async throws {
    let model = TitleModel()
    model.rows = rows
    let controller = makeCardController(rootCard: TGPlainCard(
      title: .customView(Title(model: model)),
      contentView: UIView(),
      mapManager: TGMapManager(),
      initialPosition: .extended
    ))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let scrollView = try #require(controller.topCardView?.contentScrollView)
    #expect(abs(scrollView.contentSize.height - visibleHeight(of: scrollView)) < 1)

    model.rows += 2
    try await settle()

    #expect(abs(scrollView.contentSize.height - visibleHeight(of: scrollView)) < 1)
  }

  // MARK: - Collapsed height

  @Test func collapsedHeightBalancesDeclaredTitleHeight() async throws {
    let model = TitleModel()
    model.rows = 3
    let controller = makeCardController(title: .customView(Title(model: model), collapsedHeight: Title.rowHeight))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    let titleView = try #require(cardView.titleView)
    let titleTop = titleView.convert(titleView.bounds, to: cardView).minY
    #expect(titleTop > 0)
    #expect(abs(cardView.sheetCollapsedHeight() - (2 * titleTop + Title.rowHeight)) < 1)
  }

  @Test func collapsedHeightStaysWithinHeader() async throws {
    let model = TitleModel()
    let controller = makeCardController(title: .customView(Title(model: model), collapsedHeight: 3 * Title.rowHeight))
    let window = show(controller)
    defer { window.isHidden = true }
    try await settle()

    let cardView = try #require(controller.topCardView)
    #expect(abs(cardView.sheetCollapsedHeight() - cardView.headerHeight) < 1)
  }

  // MARK: - Helpers

  private final class TitleModel: ObservableObject {
    @Published var rows = 1
  }

  /// Draws nothing that the card could find by itself
  private struct Title: View {
    static let rowHeight: CGFloat = 40

    @ObservedObject var model: TitleModel

    var body: some View {
      VStack(spacing: 0) {
        ForEach(0..<model.rows, id: \.self) { _ in
          Color.clear
            .frame(height: Self.rowHeight)
        }
      }
    }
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

  private func visibleHeight(of scrollView: UIScrollView) -> CGFloat {
    scrollView.bounds.inset(by: scrollView.adjustedContentInset).height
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
