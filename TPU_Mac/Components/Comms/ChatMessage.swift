//
//  ChatMessage.swift
//  TPU Mac
//
//  Created by ElectricS01  on 19/2/2026.
//

import MarkdownUI
import NukeUI
import PrivateUploaderAPI
import SDWebImageSwiftUI
import SwiftUI

struct ChatMessageView: View {
  let message: MessagesQuery.Data.Message
  let previousMessage: MessagesQuery.Data.Message?
  let chatOpen: Int
  let scrollProxy: ScrollViewProxy?
  @FocusState.Binding var focusedField: FocusedField?
  let unread: Bool
  let onReplyClick: (Int) -> Void
  @Binding var editingId: Int
  let readBy: [MessageReadUser]
  let userCount: Int
  let isReadByAll: Bool
  let onInputClear: () -> Void
  @EnvironmentObject var store: Store
  @EnvironmentObject var showingUserStore: ShowingUserStore
  @State private var editingMessage: String = ""
  @State private var hovered: Bool = false

  func editMessage() {
    Network.shared.apollo.perform(mutation: EditMessageMutation(input: EditMessageInput(content: GraphQLNullable<String>(stringLiteral: editingMessage), attachments: [], messageId: editingId, associationId: chatOpen))) { result in
      switch result {
      case .success:
        onInputClear()
      case let .failure(error):
        print("Failure! Error: \(error)")
      }
    }
  }

  func pinMessage(messageId: Int, pinned: Bool) {
    Network.shared.apollo.perform(mutation: EditMessageMutation(input: EditMessageInput(attachments: [], messageId: messageId, associationId: chatOpen, pinned: GraphQLNullable<Bool>(booleanLiteral: pinned)))) { result in
      switch result {
      case .success:
        onInputClear()
      case let .failure(error):
        print("Failure! Error: \(error)")
      }
    }
  }

  func deleteMessage(messageId: Int) {
    Network.shared.apollo.perform(mutation: DeleteMessageMutation(input: DeleteMessageInput(messageId: messageId, associationId: chatOpen))) { result in
      switch result {
      case .success:
        onInputClear()
      case let .failure(error):
        print("Failure! Error: \(error)")
      }
    }
  }

  func merge(message: MessagesQuery.Data.Message, previousMessage: MessagesQuery.Data.Message?) -> Bool {
    if message.userId == previousMessage?.userId, message.replyId == nil, previousMessage?.type == .message, !MessageUtils.isDifferentDay(message, previousMessage) {
      return false
    }
    return true
  }

  func pinAttributedText(_ message: MessagesQuery.Data.Message) -> AttributedString {
    var result = AttributedString(message.user?.username ?? "User has been deleted")
    result.link = URL(string: "user://\(message.user?.id ?? 0)")

    var pinned = AttributedString(" pinned ")
    pinned.foregroundColor = .secondary
    result += pinned

    var linkPart = AttributedString("a message")
    linkPart.link = URL(string: "message://\(message.replyId ?? 0)")
    result += linkPart

    var suffix = AttributedString(" to this chat. ")
    suffix.foregroundColor = .secondary
    result += suffix

    var date = AttributedString(DateUtils.dateFormat(message.createdAt))
    date.foregroundColor = .secondary
    date.font = .caption
    result += date

    return result
  }

  func joinAttributedText(_ message: MessagesQuery.Data.Message) -> AttributedString {
    var result = AttributedString(message.user?.username ?? "User has been deleted")
    result.link = URL(string: "user://\(message.user?.id ?? 0)")

    var pinned = AttributedString(" joined the chat. ")
    pinned.foregroundColor = .secondary
    result += pinned

    var date = AttributedString(DateUtils.dateFormat(message.createdAt))
    date.foregroundColor = .secondary
    date.font = .caption
    result += date

    return result
  }

  func leaveAttributedText(_ message: MessagesQuery.Data.Message) -> AttributedString {
    var result = AttributedString(message.user?.username ?? "User has been deleted")
    result.link = URL(string: "user://\(message.user?.id ?? 0)")

    var pinned = AttributedString(" left the chat. ")
    pinned.foregroundColor = .secondary
    result += pinned

    var date = AttributedString(DateUtils.dateFormat(message.createdAt))
    date.foregroundColor = .secondary
    date.font = .caption
    result += date

    return result
  }

  var body: some View {
    let dontMerge = merge(message: message, previousMessage: previousMessage)
    if dontMerge {
      Spacer(minLength: 8)
    }
    if unread {
      HStack {
        VStack { Divider().background(.red) }
        Text("New Message").font(.caption).foregroundStyle(.red).fixedSize()
        VStack { Divider().background(.red) }
      }
    }
    ChatSpacer(message: message, previousMessage: previousMessage)
    VStack {
      if message.type == .message, message.reply != nil {
        Button(action: {
          scrollProxy?.scrollTo(message.replyId)
        }) {
          HStack {
            Image(systemName: "arrow.turn.up.right").frame(width: 16, height: 16)
            ProfilePicture(avatar: message.reply?.user?.avatar, size: 16)
            Text(message.reply?.user?.username ?? "User has been deleted")
            Markdown(renderRichText(message.reply?.content ?? "Message has been deleted", users: store.coreUsers ?? []).replacingOccurrences(of: "\n", with: "")).lineLimit(1)
          }.padding(EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 0))
        }.frame(maxWidth: .infinity, alignment: .leading).buttonStyle(.plain)
      }
      HStack(alignment: .top, spacing: 6) {
        if message.type == .pin {
          HStack(alignment: .firstTextBaseline) {
            Image(systemName: "pin.fill").frame(width: 32, height: 16)

            Text(pinAttributedText(message))
          }.frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        } else if message.type == .join {
          HStack(alignment: .firstTextBaseline) {
            Image(systemName: "arrow.right").frame(width: 32, height: 16)

            Text(joinAttributedText(message))
          }.frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        } else if message.type == .leave {
          HStack(alignment: .firstTextBaseline) {
            Image(systemName: "arrow.left").frame(width: 32, height: 16)

            Text(leaveAttributedText(message))
          }.frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        } else {
          if dontMerge {
            ProfilePicture(avatar: message.user?.avatar).onTapGesture {
              showingUserStore.shownUser = store.coreUsers?.first { $0.id == message.user?.id }
              showingUserStore.isShowingUser = true
            }
          } else {
            Spacer().frame(width: 32)
          }
          VStack {
            if dontMerge {
              HStack {
                Text(message.user?.username ?? "User has been deleted").onTapGesture {
                  showingUserStore.shownUser = store.coreUsers?.first { $0.id == message.user?.id }
                  showingUserStore.isShowingUser = true
                }
                Text(DateUtils.dateFormat(message.createdAt)).foregroundColor(.secondary).font(.caption)
              }.frame(minWidth: 0,
                      maxWidth: .infinity,
                      minHeight: 0,
                      maxHeight: 10,
                      alignment: .topLeading)
            }
            if editingId != message.id {
              Markdown(renderRichText(message.content ?? "", users: store.coreUsers ?? []))
                .markdownSoftBreakMode(.lineBreak)
                .textSelection(.enabled)
                .markdownBlockStyle(\.blockquote) { configuration in
                  configuration.label
                    .padding(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 2))
                    .overlay(alignment: .leading) {
                      Rectangle().frame(width: 2)
                    }
                }
                .frame(minWidth: 0,
                       maxWidth: .infinity,
                       alignment: .leading)
            } else {
              TextField("Keep it civil!", text: $editingMessage)
                .focused($focusedField, equals: .editing)
              #if !os(iOS)
                .onExitCommand(perform: {
                  editingId = -1
                  focusedField = .sending
                })
              #endif
                .onSubmit {
                  editMessage()
                }
                .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            ForEach(message.embeds, id: \.self) { embed in
              HStack(alignment: .top) {
                VStack {
                  if let text = embed.text, embed.text != [] {
                    ForEach(Array(text.enumerated()), id: \.element) { index, line in
                      if index == 0 {
                        Text(line.text).font(.title2).lineLimit(1)
                      } else {
                        Text(line.text)
                      }
                    }
                  }
                  if let media = embed.media, embed.media != [] {
                    ForEach(media, id: \.self) { img in
                      if let upload = img.upload, img.type == .file {
                        VStack(alignment: .leading) {
                          HStack {
                            Image(systemName: "doc")
                            Text(upload.name ?? "File has been deleted.").font(.title2)
                          }
                          HStack {
                            Text(formatFileSize(upload.fileSize)).foregroundColor(.secondary)
                            Spacer().frame(maxWidth: 100)
                            Button("Download") {
                              Task {
                                await downloadFile(img.attachment ?? "")
                              }
                            }
                          }
                        }.padding()
                      } else if img.mimeType != "image/gif" {
                        let widthScale = 600 / CGFloat(img.width ?? 600)
                        let heightScale = 400 / CGFloat(img.height ?? 400)
                        let scale = min(widthScale, heightScale, 1)

                        let finalWidth = CGFloat(img.width ?? 600) * scale
                        let finalHeight = CGFloat(img.height ?? 400) * scale

                        LazyImage(url: URL(string: img.attachment == nil ? ("https://i.electrics01.com" + (img.proxyUrl ?? "")) : ("https://i.electrics01.com/i/" + (img.attachment ?? "")))) { state in
                          if let image = state.image {
                            image.resizable()
                              .scaledToFit()
                              .frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                              .padding(4)
                          } else if state.error != nil {
                            Color.red.frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              .aspectRatio(CGFloat(img.width ?? 600) / CGFloat(img.height ?? 400), contentMode: .fit)
                              .padding(4)
                          } else {
                            ZStack {
                              RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(.secondary.opacity(0.1)).frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              ProgressView()
                            }.frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              .aspectRatio(CGFloat(img.width ?? 600) / CGFloat(img.height ?? 400), contentMode: .fit)
                              .padding(4)
                          }
                        }
                      } else {
                        HStack {
                          let widthScale = 600 / CGFloat(img.width ?? 600)
                          let heightScale = 400 / CGFloat(img.height ?? 400)
                          let scale = min(widthScale, heightScale, 1)

                          let finalWidth = CGFloat(img.width ?? 600) * scale
                          let finalHeight = CGFloat(img.height ?? 400) * scale

                          WebImage(url: URL(string: img.attachment == nil ? ("https://i.electrics01.com" + (img.proxyUrl ?? "")) : ("https://i.electrics01.com/i/" + (img.attachment ?? "")))) { image in
                            image.resizable()
                              .scaledToFit()
                              .frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                              .padding(4)
                          } placeholder: {
                            ZStack {
                              RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(.secondary.opacity(0.1)).frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              ProgressView()
                            }.frame(maxWidth: finalWidth, maxHeight: finalHeight)
                              .aspectRatio(CGFloat(img.width ?? 600) / CGFloat(img.height ?? 400), contentMode: .fit)
                              .padding(4)
                          }
                        }
                      }
                    }
                  }
                }.padding(embed.text ?? [] != [] ? 8 : 0)
              }.background().clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }.frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)
          }
        }
        #if os(macOS)
          if scrollProxy != nil {
            HStack {
              if hovered {
                Spacer()
                Button(action: {
                  onReplyClick(message.id)
                }) {
                  Image(systemName: "arrowshape.turn.up.left.fill").frame(width: 16, height: 16)
                }.buttonStyle(.borderless).frame(width: 20, height: 20)
                if message.type == .message {
                  if store.coreUser?.id == message.userId {
                    Button(action: {
                      deleteMessage(messageId: message.id)
                    }) {
                      Image(systemName: "trash.fill").frame(width: 16, height: 16)
                    }.buttonStyle(.borderless).frame(width: 20, height: 20)
                  }
                  Button(action: {
                    pinMessage(messageId: message.id, pinned: message.pinned)
                  }) {
                    Image(systemName: message.pinned ? "pin.slash.fill" : "pin.fill").frame(width: 16, height: 16)
                  }.buttonStyle(.borderless).frame(width: 20, height: 20)
                  if store.coreUser?.id == message.userId {
                    Button(action: {
                      if editingId != message.id {
                        editingId = message.id
                        editingMessage = message.content ?? ""
                        focusedField = .editing
                      } else {
                        editingId = -1
                        focusedField = .sending
                      }
                    }) {
                      Image(systemName: "pencil").frame(width: 16, height: 16)
                    }.buttonStyle(.borderless).frame(width: 20, height: 20)
                  }
                }
              }
            }.frame(width: 104, height: 20)
          }
        #endif
        if isReadByAll {
          Image(systemName: "checkmark.circle.fill").frame(width: 20, height: 20)
        }
      }
    }.padding(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)).id(message.id)
      .contentShape(Rectangle())
      .contextMenu {
        if !readBy.isEmpty {
          Menu {
            ForEach(readBy, id: \.userName) { by in
              Button {
                showingUserStore.shownUser = store.coreUsers?.first { $0.id == by.userId }
                showingUserStore.isShowingUser = true
              } label: {
                Text(by.userName)
              }
            }
          } label: {
            Label("Read by \(readBy.count) of \(userCount)", systemImage: "eye")
          }
        } else {
          Label("Read by 0 of \(userCount)", systemImage: "eye.slash").foregroundStyle(.secondary)
        }
        if message.type == .message, store.coreUser?.id == message.userId {
          Button {
            if editingId != message.id {
              editingId = message.id
              editingMessage = message.content ?? ""
              focusedField = .editing
            } else {
              editingId = -1
              focusedField = .sending
            }
          } label: {
            Label("Edit message", systemImage: "pencil")
          }
        }
        Button {
          onReplyClick(message.id)
        } label: {
          Label("Reply", systemImage: "arrowshape.turn.up.left.fill")
        }
        Button {
          copyToClipboard(message.content ?? "Message was deleted")
        } label: {
          Label("Copy Text", systemImage: "document.on.document")
        }
        if message.type == .message {
          Button {
            pinMessage(messageId: message.id, pinned: message.pinned)
          } label: {
            Label("Pin message", systemImage: message.pinned ? "pin.slash.fill" : "pin.fill")
          }
          Divider()
          Button {
            deleteMessage(messageId: message.id)
          } label: {
            Label("Delete Message", systemImage: "trash.fill").tint(.red)
          }
        }
        Divider()
        Button {
          copyToClipboard(String(message.id))
        } label: {
          Label("Copy Message ID", systemImage: "person.text.rectangle")
        }
      }
      .background(Color(hovered ? Color.primary : .clear).opacity(0.1))
      .onHover { hover in
        hovered = hover
      }
      .environment(\.openURL, OpenURLAction { url in
        switch url.scheme {
        case "mention":
          if let idString = url.host,
             let id = Int(idString)
          {
            showingUserStore.shownUser = store.coreUsers?.first { $0.id == id }
            showingUserStore.isShowingUser = true
          }
          return .handled

        case "user":
          showingUserStore.shownUser = store.coreUsers?.first { $0.id == message.user?.id }
          showingUserStore.isShowingUser = true
          return .handled

        case "message":
          if let id = Int(url.host ?? "") {
            scrollProxy?.scrollTo(id)
          }
          return .handled

        default:
          return .systemAction
        }
      })
  }
}
