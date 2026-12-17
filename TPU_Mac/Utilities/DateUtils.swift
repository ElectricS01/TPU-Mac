//
//  DateUtils.swift
//  TPU_Mac
//
//  Created by ElectricS01  on 5/3/2026.
//

import SwiftUI

enum DateUtils {
  private static let formatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
    return formatter
  }()

  private static let longFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "dd/MM/yyyy HH:mm:ss"
    return formatter
  }()

  private static let shortFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "dd MMMM yyyy"
    return formatter
  }()

  static func parse(_ date: String?) -> Date? {
    guard let date else { return nil }
    return formatter.date(from: date)
  }

  static func dateFormat(_ date: String?) -> String {
    guard let date = parse(date) else {
      return "Invalid Date"
    }

    return longFormatter.string(from: date)
  }

  static func shortDateFormat(_ date: String?) -> String {
    guard let date = parse(date) else {
      return "Invalid Date"
    }

    return shortFormatter.string(from: date)
  }

  static func relativeFormat(_ date: String?) -> String {
    guard let date = parse(date) else {
      return "Invalid Date"
    }

    let relFormatter = RelativeDateTimeFormatter()
    relFormatter.unitsStyle = .full
    return relFormatter.localizedString(for: date, relativeTo: Date.now)
  }
}
