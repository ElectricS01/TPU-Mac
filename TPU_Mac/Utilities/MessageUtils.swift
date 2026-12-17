//
//  MessageUtils.swift
//  TPU Mac
//
//  Created by ElectricS01  on 18/12/2026.
//

import Foundation
import PrivateUploaderAPI

class MessageUtils {
  static func isDifferentDay(_ message: MessagesQuery.Data.Message, _ previousMessage: MessagesQuery.Data.Message?) -> Bool {
    guard let previousMessage else {
      return true
    }

    guard let first = DateUtils.parse(message.createdAt),
          let second = DateUtils.parse(previousMessage.createdAt)
    else {
      return false
    }

    return !Calendar.current.isDate(first, inSameDayAs: second)
  }
}
