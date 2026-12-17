//
//  ChatSpacer.swift
//  TPU Mac
//
//  Created by ElectricS01  on 18/12/2026.
//

import PrivateUploaderAPI
import SwiftUI

struct ChatSpacer: View {
  let message: MessagesQuery.Data.Message
  let previousMessage: MessagesQuery.Data.Message?

  var body: some View {
    if MessageUtils.isDifferentDay(message, previousMessage) {
      HStack {
        VStack { Divider() }

        Text(DateUtils.shortDateFormat(message.createdAt)).font(.caption).foregroundColor(.primary.opacity(0.3)).fixedSize()

        VStack { Divider() }
      }
    }
  }
}
