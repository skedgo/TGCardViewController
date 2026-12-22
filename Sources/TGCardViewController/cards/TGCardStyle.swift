//
//  TGCardStyle.swift
//  TGCardViewController
//
//  Created by Adrian Schönig on 29.04.19.
//  Copyright © 2019 SkedGo Pty Ltd. All rights reserved.
//

import UIKit

public struct TGCardStyle {
  
  public static let `default` = TGCardStyle()

  /// Font to use for title. Defaults to the bold Title 1 text style on
  /// iOS 26 and later, like the titles of the sheets in Apple's apps, such as
  /// Find My, and to bold system font with size 17pt before.
  public var titleFont: UIFont = {
    if #available(iOS 26.0, *) {
      if let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title1).withSymbolicTraits(.traitBold) {
        return UIFont(descriptor: descriptor, size: descriptor.pointSize)
      } else {
        return .preferredFont(forTextStyle: .title1)
      }
    } else {
      return .boldSystemFont(ofSize: 17)
    }
  }() {
    didSet { hasCustomTitleFont = true }
  }

  /// Font to use for the title when the header also has a subtitle. Defaults
  /// to the bold Title 2 text style on iOS 26 and later, like a sheet's
  /// navigation bar with a subtitle, and to `nil` before, or when `titleFont`
  /// is customised.
  ///
  /// When `nil`, the title uses `titleFont` with or without a subtitle.
  public var titleFontWithSubtitle: UIFont? {
    get {
      switch subtitledTitleFont {
      case .automatic: return hasCustomTitleFont ? nil : Self.defaultTitleFontWithSubtitle
      case .custom(let font): return font
      }
    }
    set { subtitledTitleFont = .custom(newValue) }
  }

  private enum SubtitledTitleFont {
    case automatic
    case custom(UIFont?)
  }

  private var subtitledTitleFont = SubtitledTitleFont.automatic
  private var hasCustomTitleFont = false

  private static var defaultTitleFontWithSubtitle: UIFont? {
    if #available(iOS 26.0, *) {
      if let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title2).withSymbolicTraits(.traitBold) {
        return UIFont(descriptor: descriptor, size: descriptor.pointSize)
      } else {
        return .preferredFont(forTextStyle: .title2)
      }
    } else {
      return nil
    }
  }

  /// Title colour, defaults to system label color
  public var titleTextColor: UIColor = .label

  /// Font to use for subtitles. Defaults to the Subheadline text style on
  /// iOS 26 and later, and to system font with size 15pt before.
  public var subtitleFont: UIFont = {
    if #available(iOS 26.0, *) {
      return .preferredFont(forTextStyle: .subheadline)
    } else {
      return .systemFont(ofSize: 15)
    }
  }()

  /// Colour for subtitles, defaults to secondary label color
  public var subtitleTextColor: UIColor = .secondaryLabel

  /// Colour to use for the background, defaults to system background color
  public var backgroundColor: UIColor = {
    if #available(iOS 26.0, *) {
      return .clear
    } else {
      return .systemBackground
    }
  }()
  
  /// Colour to fade in behind the card in a system sheet, as the sheet moves
  /// up from collapsed, and which fully shows when it's peaking or extended.
  /// Defaults to `nil`, i.e., none.
  ///
  /// Use this when `backgroundColor` is clear, so that the content of a raised
  /// card sits on a calm background rather than on whatever shines through
  /// the sheet's glass from the map, while a collapsed sheet still shows its
  /// material.
  ///
  /// - Note: Only used when the cards show in a system sheet; the classic card
  ///   keeps its own look.
  public var expandedBackgroundColor: UIColor? = nil
  
  /// Colour to use for the grab handle on the card, defaults to system secondary label color
  public var grabHandleColor: UIColor = .secondaryLabel
  
  /// Colour for the cross is close button, defaults to system secondary label
  public var closeButtonCrossColor: UIColor = .secondaryLabel


  /// Colour for the close button's background, defaults to tertiary system grouped background
  public var closeButtonBackgroundColor: UIColor = .tertiarySystemGroupedBackground
  
}
