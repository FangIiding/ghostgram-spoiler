import Foundation
import UIKit
import Display
import SwiftSignalKit
import Postbox
import TelegramCore
import AccountContext
import GGCore
import GGHooks
import ChatListUI
import GGFeaturesShared

/// The blocked list of each account, for «Скрыть сообщения заблокированных» and automatic spoiler
/// masking of blocked users' messages in groups/channels. One loader per account, only while either
/// switch is on; it walks every page (the old code stopped at the first 200), updates immediately on
/// local or server block/unblock events, and is refreshed from the foreground scheduler — chat
/// screens never create their own lists any more.
/// Lookups read an immutable set: the history builder and decoration pipeline ask for every message.
final class GGGhostBlockedPeers {
    static let shared = GGGhostBlockedPeers()

    private let sets = Atomic<[GGAccountID: Set<PeerId>]>(value: [:])
    // Main thread.
    private var loaders: [GGAccountID: (BlockedPeersContext, Disposable)] = [:]

    private init() {
    }

    static func needsBlockedList(for account: GGAccountID) -> Bool {
        return GGGhostSettings.hideBlockedMessages.value(for: account) || GGGhostSettings.spoilerBlockedMessages.value(for: account)
    }

    static func isBlockedAuthor(authorId: PeerId?, chatPeerId: PeerId, accountPeerId: PeerId, blockedPeerIds: Set<PeerId>) -> Bool {
        let namespace = chatPeerId.namespace
        guard namespace == Namespaces.Peer.CloudGroup || namespace == Namespaces.Peer.CloudChannel else {
            return false
        }
        guard let authorId = authorId, authorId != accountPeerId, authorId != chatPeerId else {
            return false
        }
        return blockedPeerIds.contains(authorId)
    }

    func contains(_ peerId: PeerId, account: GGAccountID) -> Bool {
        return self.sets.with { $0[account]?.contains(peerId) ?? false }
    }

    /// Immediate incremental update when a peer is blocked or unblocked locally or from another device.
    func setBlocked(_ peerId: PeerId, isBlocked: Bool, account: GGAccountID) {
        guard GGGhostBlockedPeers.needsBlockedList(for: account) else {
            return
        }
        var changed = false
        let _ = self.sets.modify { current in
            var current = current
            var peerIds = current[account] ?? Set<PeerId>()
            if isBlocked {
                changed = peerIds.insert(peerId).inserted
            } else {
                changed = peerIds.remove(peerId) != nil
            }
            current[account] = peerIds
            return current
        }
        if changed {
            Queue.mainQueue().async {
                GGMessageDecorationHooks.redrawAll()
            }
        }
    }

    /// Main thread.
    func reload(context: AccountContext) {
        let account = context.account.id.gg
        if self.loaders[account] != nil {
            return
        }
        let blockedContext = BlockedPeersContext(account: context.account, subject: .blocked)
        let disposable = (blockedContext.state
        |> deliverOnMainQueue).start(next: { [weak self, weak blockedContext] state in
            guard let self = self else {
                return
            }
            if state.canLoadMore {
                if !state.isLoadingMore {
                    blockedContext?.loadMore()
                }
                return
            }
            let peerIds = Set(state.peers.map { $0.peerId })
            var changed = false
            let _ = self.sets.modify { current in
                var current = current
                if current[account] != peerIds {
                    changed = true
                }
                current[account] = peerIds
                return current
            }
            // Done: drop the context, the set is what the hooks read.
            Queue.mainQueue().async {
                if let (_, disposable) = self.loaders.removeValue(forKey: account) {
                    disposable.dispose()
                }
                if changed {
                    GGMessageDecorationHooks.redrawAll()
                }
            }
        })
        self.loaders[account] = (blockedContext, disposable)
    }

    func clear(account: GGAccountID) {
        if let (_, disposable) = self.loaders.removeValue(forKey: account) {
            disposable.dispose()
        }
        var hadEntries = false
        let _ = self.sets.modify { current in
            var current = current
            if let existing = current.removeValue(forKey: account), !existing.isEmpty {
                hadEntries = true
            }
            return current
        }
        if hadEntries {
            Queue.mainQueue().async {
                GGMessageDecorationHooks.redrawAll()
            }
        }
    }

    private func isBlockedGroupMessage(_ message: Message, account: GGAccountID, accountPeerId: PeerId) -> Bool {
        let blockedPeerIds = self.sets.with { $0[account] }
        guard let blockedPeerIds = blockedPeerIds, !blockedPeerIds.isEmpty else {
            return false
        }
        return GGGhostBlockedPeers.isBlockedAuthor(
            authorId: message.author?.id,
            chatPeerId: message.id.peerId,
            accountPeerId: accountPeerId,
            blockedPeerIds: blockedPeerIds
        )
    }

    /// Whether a message of a group or channel is hidden completely because its author is blocked.
    func isHidden(_ message: Message, account: GGAccountID, accountPeerId: PeerId) -> Bool {
        if !GGGhostSettings.hideBlockedMessages.value(for: account) {
            return false
        }
        return self.isBlockedGroupMessage(message, account: account, accountPeerId: accountPeerId)
    }

    /// Whether a message of a group or channel should be automatically covered with Telegram's native
    /// spoiler mosaic because its author is blocked.
    func isSpoilered(_ message: Message, account: GGAccountID, accountPeerId: PeerId) -> Bool {
        if !GGGhostSettings.spoilerBlockedMessages.value(for: account) || GGGhostSettings.hideBlockedMessages.value(for: account) {
            return false
        }
        return self.isBlockedGroupMessage(message, account: account, accountPeerId: accountPeerId)
    }

    static func register() {
        GGAccountHooks.peerBlockedDidChange.register({ accountId, peerId, isBlocked in
            GGGhostBlockedPeers.shared.setBlocked(peerId, isBlocked: isBlocked, account: accountId.gg)
        })
        GGMessageDecorationHooks.decorations.register({ decoration, decorationContext in
            let context = decorationContext.context
            if GGGhostBlockedPeers.shared.isSpoilered(decorationContext.message, account: context.account.id.gg, accountPeerId: context.account.peerId) {
                decoration.forcesSpoilers = true
                decoration.revealsSpoilers = false
            }
        }, order: 400)
        GGChatScreenHooks.hidesMessage.register({ message, context, _ in
            return GGGhostBlockedPeers.shared.isHidden(message, account: context.account.id.gg, accountPeerId: context.account.peerId)
        })
        GGChatListHooks.previewText.register({ rowContext in
            let context = rowContext.context
            guard let message = rowContext.messages.last?._asMessage() else {
                return nil
            }
            if !GGGhostBlockedPeers.shared.isHidden(message, account: context.account.id.gg, accountPeerId: context.account.peerId) {
                return nil
            }
            let fontSize = context.sharedContext.currentPresentationData.with { $0 }.listsFontSize.itemListBaseFontSize
            return NSAttributedString(string: GGStrings.GhostMode.Blocked.hiddenPreview, font: Font.regular(floor(fontSize * 15.0 / 17.0)), textColor: rowContext.theme.chatList.messageTextColor)
        }, order: 200)
        // The author line of a hidden message goes with it.
        GGChatListHooks.hidesLastMessageAuthor.register({ rowContext in
            let context = rowContext.context
            guard let message = rowContext.messages.last?._asMessage() else {
                return false
            }
            return GGGhostBlockedPeers.shared.isHidden(message, account: context.account.id.gg, accountPeerId: context.account.peerId)
        })
    }
}
