//
//  DefaultTitleTests.swift
//  TGCardViewControllerTests
//
//  Created by Claude Code on 22/12/2026.
//  Copyright © 2026 SkedGo Pty Ltd. All rights reserved.
//

import Testing
import UIKit

@testable import TGCardViewController

@MainActor
struct DefaultTitleTests {

  // MARK: - Fonts

  @Test func customTitleFontAlsoAppliesWithSubtitle() {
    var style = TGCardStyle()
    style.titleFont = .systemFont(ofSize: 11)

    #expect(titleFont(subtitle: nil, style: style) == style.titleFont)
    #expect(titleFont(subtitle: "Subtitle", style: style) == style.titleFont)
  }

  @Test func customTitleFontWithSubtitleWinsInAnyOrder() {
    let withSubtitle = UIFont.systemFont(ofSize: 9)
    var style = TGCardStyle()
    style.titleFontWithSubtitle = withSubtitle
    style.titleFont = .systemFont(ofSize: 11)

    #expect(titleFont(subtitle: nil, style: style) == style.titleFont)
    #expect(titleFont(subtitle: "Subtitle", style: style) == withSubtitle)
  }

  @Test func titleFontWithSubtitleCanBeTurnedOff() {
    var style = TGCardStyle()
    style.titleFontWithSubtitle = nil

    #expect(titleFont(subtitle: "Subtitle", style: style) == style.titleFont)
  }

  @Test func defaultTitleIsSmallerWithSubtitle() {
    guard #available(iOS 26.0, *) else { return }

    let style = TGCardStyle()
    #expect(titleFont(subtitle: "Subtitle", style: style).pointSize < titleFont(subtitle: nil, style: style).pointSize)
  }

  // MARK: - Helpers

  private func titleFont(subtitle: String?, style: TGCardStyle) -> UIFont {
    let view = TGCardDefaultTitleView.newInstance()
    view.prepare(title: "Title", subtitle: subtitle, style: style)
    return view.titleLabel.font
  }

}
