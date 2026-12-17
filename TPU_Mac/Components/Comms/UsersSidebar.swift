//
//  UsersSidebar.swift
//  TPU_Mac
//
//  Created by ElectricS01  on 18/12/2026.
//

import PrivateUploaderAPI
import SwiftUI

struct UserSidebar: View {
  var chatOpen = -1
  var typingEvents: [OnTypingSubscription.Data.OnTyping] = []

  @EnvironmentObject var store: Store
  @EnvironmentObject var chatsListStore: ChatsListStore

  private var chatUsers: [StateQuery.Data.TrackedUser] {
    guard let association = chatsListStore.chats.first(where: { $0.association?.id == chatOpen }),
          let coreUsers = store.coreUsers
    else { return [] }

    return association.users.compactMap { member in
      coreUsers.first { $0.id == member.user?.id }
    }
  }

  private var onlineUsers: [StateQuery.Data.TrackedUser] {
    chatUsers.filter { $0.status.value != .offline }
  }

  private var offlineUsers: [StateQuery.Data.TrackedUser] {
    chatUsers.filter { $0.status.value == .offline }
  }

  var body: some View {
    let chatId: Int = chatsListStore.chats.first { $0.association?.id == chatOpen }?.id ?? -1
    if !onlineUsers.isEmpty {
      Section("Online") {
        ForEach(onlineUsers, id: \.id) { user in
          UserRow(user: user, isTyping: typingEvents.contains(where: { $0.user.username == user.username && $0.chatId == chatId }))
        }
      }
    }

    if !offlineUsers.isEmpty {
      Section("Offline") {
        ForEach(offlineUsers, id: \.id) { user in
          UserRow(user: user, isOffline: true, isTyping: typingEvents.contains(where: { $0.user.username == user.username && $0.chatId == chatId }))
        }
      }
    }
  }
}
