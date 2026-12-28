import Foundation
import SwiftData
import OSLog

/*
 端末内の現在ユーザーを解決・管理するユーティリティです。
 */
enum CurrentUserManager {
  private static let logger = Logger(subsystem: AppConstants.Logging.subsystem, category: AppConstants.Logging.Categories.currentUserManager)

  /*
   保存済み ID から現在ユーザーを取得します。
   */
  static func fetchCurrentUser(
    modelContext: ModelContext,
    storedUserId: String
  ) -> User? {
    guard !storedUserId.isEmpty,
          let id = UUID(uuidString: storedUserId) else {
      logger.debug(AppConstants.Logging.Messages.CurrentUserManager.cannotFetchCurrentUser)
      return nil
    }
    
    let targetId = id
    var descriptor = FetchDescriptor<User>(
      predicate: #Predicate<User> { user in
        user.id == targetId
      }
    )
    descriptor.fetchLimit = 1
    
    let user: User?
    do {
      user = try modelContext.fetch(descriptor).first
    } catch {
      logger.error("\(AppConstants.Logging.Messages.CurrentUserManager.failedToFetchCurrentUser): \(error.localizedDescription)")
      user = nil
    }
    
    if let user = user {
      logger.debug("\(AppConstants.Logging.Messages.CurrentUserManager.fetchedCurrentUser): \(user.username)")
    } else {
      logger.warning("\(AppConstants.Logging.Messages.CurrentUserManager.noUserWithStoredId): \(storedUserId)")
    }
    
    return user
  }

  /*
   データベースから最初のユーザーを取得します（パフォーマンス最適化のためfetchLimit=1）。
   */
  private static func fetchFirstUser(modelContext: ModelContext) -> User? {
    var descriptor = FetchDescriptor<User>()
    descriptor.fetchLimit = 1
    
    let user: User?
    do {
      user = try modelContext.fetch(descriptor).first
    } catch {
      logger.error("\(AppConstants.Logging.Messages.CurrentUserManager.failedToFetchFirstUser): \(error.localizedDescription)")
      user = nil
    }
    
    return user
  }

  /*
   出品時に所有者ユーザーを解決し、プロフィール情報を更新します。
   */
  static func resolveOwner(
    modelContext: ModelContext,
    storedUserId: inout String,
    username: String,
    location: String
  ) -> (user: User, isNew: Bool) {
    if let existing = fetchCurrentUser(
      modelContext: modelContext,
      storedUserId: storedUserId
    ) {
      existing.username = username
      existing.location = location
      logger.debug("\(AppConstants.Logging.Messages.CurrentUserManager.updatedExistingUserProfile): \(existing.username)")
      return (existing, false)
    }

    if let existing = fetchFirstUser(modelContext: modelContext) {
      storedUserId = existing.id.uuidString
      existing.username = username
      existing.location = location
      logger.debug("\(AppConstants.Logging.Messages.CurrentUserManager.updatedFirstAvailableUserProfile): \(existing.username)")
      return (existing, false)
    }

    let user = User(username: username, location: location)
    storedUserId = user.id.uuidString
    logger.info("\(AppConstants.Logging.Messages.CurrentUserManager.createdNewUser): \(user.username)")
    return (user, true)
  }

  /*
   プロフィール画面向けに現在ユーザーを返します。
   未作成の場合はデフォルトユーザーを bootstrap します。
   */
  static func currentOrBootstrapUser(
    modelContext: ModelContext,
    storedUserId: inout String
  ) -> User? {
    if let user = fetchCurrentUser(
      modelContext: modelContext,
      storedUserId: storedUserId
    ) {
      return user
    }

    if let existing = fetchFirstUser(modelContext: modelContext) {
      storedUserId = existing.id.uuidString
      logger.debug("\(AppConstants.Logging.Messages.CurrentUserManager.bootstrappedToFirstAvailableUser): \(existing.username)")
      return existing
    }

    let user = User(
      username: AppConstants.Defaults.State.username,
      location: AppConstants.Defaults.State.location
    )
    modelContext.insert(user)
    storedUserId = user.id.uuidString
    do {
      try modelContext.save()
    } catch {
      logger.error("\(AppConstants.Logging.Messages.CurrentUserManager.failedToSaveBootstrappedUser): \(error.localizedDescription)")
    }
    logger.info("\(AppConstants.Logging.Messages.CurrentUserManager.bootstrappedNewDefaultUser): \(user.username)")
    return user
  }
}
