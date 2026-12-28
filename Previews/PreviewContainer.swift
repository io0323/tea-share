import Foundation
import SwiftData
import OSLog

/*
 プレビュー・開発用のModelContainerを提供するヘルパーです。
 */
enum PreviewContainer {
  private static let logger = Logger(subsystem: AppConstants.Logging.subsystem, category: AppConstants.Logging.Categories.previewContainer)

  /*
   サンプルデータを投入済みのModelContainerを返します。
   */
  static var shared: ModelContainer = {
    let schema = Schema([TeaLeaf.self, User.self, Trade.self])
    let configuration = ModelConfiguration(isStoredInMemoryOnly: AppConstants.ModelConfig.isStoredInMemoryOnlyForPreview)

    do {
      let container = try ModelContainer(
        for: schema,
        configurations: [configuration]
      )
      insertSampleDataIfNeeded(context: container.mainContext)
      Self.logger.info(AppConstants.PreviewUI.LogMessages.initializedSuccessfully)
      return container
    } catch {
      Self.logger.error("\(AppConstants.PreviewUI.LogMessages.initializationFailed): \(error.localizedDescription)")
      fatalError("\(AppConstants.PreviewUI.LogMessages.initializationFailed): \(error.localizedDescription)")
    }
  }()

  /*
   画面プレビュー向けの茶葉サンプルを返します。
   */
  static var sampleTeaLeaves: [TeaLeaf] {
    let owners = sampleUsers
    let now = AppConstants.Defaults.State.currentDate
    let calendar = AppConstants.DateFormatters.calendar
    let c1 = randomCoordinate()
    let c2 = randomCoordinate()
    let c3 = randomCoordinate()
    let c4 = randomCoordinate()

    return [
      TeaLeaf(
        name: AppConstants.PreviewUI.TeaData.Tea1.name,
        brand: AppConstants.PreviewUI.TeaData.Tea1.brand,
        category: AppConstants.PreviewUI.Categories.greenTea,
        remainingGrams: AppConstants.PreviewUI.sampleTeaRemainingGrams[0],
        expiryDate: calendar.date(byAdding: AppConstants.UI.Layout.CalendarComponents.month, value: AppConstants.PreviewUI.sampleTeaExpiryMonths[0], to: now)
          ?? now,
        description: AppConstants.PreviewUI.TeaData.Tea1.description,
        latitude: c1.latitude,
        longitude: c1.longitude,
        tradeStatus: .available,
        owner: owners[0]
      ),
      TeaLeaf(
        name: AppConstants.PreviewUI.TeaData.Tea2.name,
        brand: AppConstants.PreviewUI.TeaData.Tea2.brand,
        category: AppConstants.PreviewUI.Categories.blackTea,
        remainingGrams: AppConstants.PreviewUI.sampleTeaRemainingGrams[1],
        expiryDate: calendar.date(byAdding: AppConstants.UI.Layout.CalendarComponents.month, value: AppConstants.PreviewUI.sampleTeaExpiryMonths[1], to: now)
          ?? now,
        description: AppConstants.PreviewUI.TeaData.Tea2.description,
        latitude: c2.latitude,
        longitude: c2.longitude,
        tradeStatus: .available,
        owner: owners[1]
      ),
      TeaLeaf(
        name: AppConstants.PreviewUI.TeaData.Tea3.name,
        brand: AppConstants.PreviewUI.TeaData.Tea3.brand,
        category: AppConstants.PreviewUI.Categories.oolongTea,
        remainingGrams: AppConstants.PreviewUI.sampleTeaRemainingGrams[2],
        expiryDate: calendar.date(byAdding: AppConstants.UI.Layout.CalendarComponents.month, value: AppConstants.PreviewUI.sampleTeaExpiryMonths[2], to: now)
          ?? now,
        description: AppConstants.PreviewUI.TeaData.Tea3.description,
        latitude: c3.latitude,
        longitude: c3.longitude,
        tradeStatus: .pending,
        owner: owners[2]
      ),
      TeaLeaf(
        name: AppConstants.PreviewUI.TeaData.Tea4.name,
        brand: AppConstants.PreviewUI.TeaData.Tea4.brand,
        category: AppConstants.PreviewUI.Categories.herbalTea,
        remainingGrams: AppConstants.PreviewUI.sampleTeaRemainingGrams[3],
        expiryDate: calendar.date(byAdding: AppConstants.UI.Layout.CalendarComponents.month, value: AppConstants.PreviewUI.sampleTeaExpiryMonths[3], to: now)
          ?? now,
        description: AppConstants.PreviewUI.TeaData.Tea4.description,
        latitude: c4.latitude,
        longitude: c4.longitude,
        tradeStatus: .available,
        owner: owners[0]
      )
    ]
  }

  /*
   画面プレビュー向けのユーザーサンプルを返します。
   */
  static var sampleUsers: [User] {
    [
      User(username: AppConstants.PreviewUI.Users.username1, location: AppConstants.PreviewUI.Users.location1),
      User(username: AppConstants.PreviewUI.Users.username2, location: AppConstants.PreviewUI.Users.location2),
      User(username: AppConstants.PreviewUI.Users.username3, location: AppConstants.PreviewUI.Users.location3)
    ]
  }

  /*
   サンプルデータが未投入のときのみコンテキストへ投入します。
   */
  private static func insertSampleDataIfNeeded(context: ModelContext) {
    let descriptor = FetchDescriptor<TeaLeaf>()
    let currentCount: Int
    do {
      currentCount = try context.fetchCount(descriptor)
    } catch {
      Self.logger.error("\(AppConstants.PreviewUI.LogMessages.failedToFetchCount): \(error.localizedDescription)")
      currentCount = 0
    }
    
    guard currentCount == 0 else {
      Self.logger.debug("\(AppConstants.PreviewUI.LogMessages.sampleDataAlreadyExists) (\(currentCount) tea leaves)")
      return
    }

    Self.logger.info(AppConstants.PreviewUI.LogMessages.insertingSampleData)
    let owners = sampleUsers
    owners.forEach { context.insert($0) }

    let teas = sampleTeaLeaves
    teas.forEach { context.insert($0) }

    let tradeIndex = AppConstants.PreviewUI.sampleTradeTeaIndex
    let requesterIndex = AppConstants.PreviewUI.sampleTradeRequesterIndex
    let ownerIndex = AppConstants.PreviewUI.sampleTradeOwnerIndex
    
    if teas.count > tradeIndex && owners.count > max(requesterIndex, ownerIndex) {
      let trade = Trade(
        teaLeaf: teas[tradeIndex],
        requester: owners[requesterIndex],
        owner: owners[ownerIndex],
        status: .pending
      )
      context.insert(trade)
    }
    Self.logger.info(AppConstants.PreviewUI.LogMessages.sampleDataInsertionCompleted)
  }

  /*
   東京駅近辺にランダムな座標を生成します。
   */
  private static func randomCoordinate() -> (
    latitude: Double,
    longitude: Double
  ) {
    let latitude = AppConstants.Location.defaultLatitude + Double.random(in: AppConstants.PreviewUI.coordinateRange)
    let longitude = AppConstants.Location.defaultLongitude + Double.random(in: AppConstants.PreviewUI.coordinateRange)
    return (latitude, longitude)
  }
}
