import SwiftUI
import SwiftData
import MapKit
import OSLog

/*
 茶葉カードから遷移する詳細画面です。
 */
struct TeaLeafDetailView: View {
  private static let logger = Logger(subsystem: AppConstants.Logging.subsystem, category: AppConstants.Logging.Categories.teaLeafDetailView)
  
  @Environment(\.modelContext) private var modelContext
  @Bindable var teaLeaf: TeaLeaf
  @State private var isEditingDetail = AppConstants.Defaults.UI.isEditingDetail
  @State private var editableRemainingGrams = AppConstants.Defaults.State.editableRemainingGrams
  @State private var editableExpiryDate = AppConstants.Defaults.State.currentDate
  @State private var editableDescription = AppConstants.Defaults.State.editableDescription
  @State private var isShowingSaveError = AppConstants.Defaults.UI.isShowingSaveError
  @State private var saveErrorMessage = AppConstants.Defaults.State.saveErrorMessage
  @State private var isShowingTradeRequestAlert = AppConstants.Defaults.UI.isShowingTradeRequestAlert
  @State private var tradeRequestMessage = AppConstants.Defaults.State.tradeRequestMessage
  @Query private var users: [User]
  @AppStorage(AppConstants.Storage.currentUserIdKey)
  private var currentUserId = AppConstants.Defaults.State.emptyString

  var body: some View {
    ScrollView {
      VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.card) {
        if !teaLeaf.imagePath.isEmpty {
          imageSection
        }
        headerCard
        statusSection
        quickStatusSection
        tradeRequestSection
        detailSection
      }
      .padding(AppConstants.UI.Layout.Padding.extraLarge)
    }
    .navigationTitle(AppConstants.UI.Navigation.Titles.teaDetail)
    .navigationBarTitleDisplayMode(AppConstants.UI.Layout.NavigationBar.titleDisplayMode)
    .toolbar {
      ToolbarItem(placement: AppConstants.UI.ToolbarPlacement.topBarTrailing) {
        Button(isEditingDetail ? AppConstants.UI.Navigation.Toolbar.Buttons.done : AppConstants.UI.Navigation.Toolbar.Buttons.edit) {
          if isEditingDetail {
            commitDetailEdits()
          } else {
            startEditingDetail()
          }
        }
      }
      if isEditingDetail {
        ToolbarItem(placement: AppConstants.UI.ToolbarPlacement.topBarLeading) {
          Button(AppConstants.UI.Navigation.Toolbar.Buttons.cancel, role: AppConstants.UI.ButtonRole.cancel) {
            cancelEditingDetail()
          }
        }
      }
    }
    .alert(AppConstants.UI.Alerts.Titles.saveError, isPresented: $isShowingSaveError) {
      Button(AppConstants.UI.Alerts.Buttons.ok, role: AppConstants.UI.ButtonRole.cancel) {}
    } message: {
      Text(saveErrorMessage)
    }
    .alert(AppConstants.UI.Alerts.Titles.tradeRequest, isPresented: $isShowingTradeRequestAlert) {
      Button(AppConstants.UI.Alerts.Buttons.ok, role: AppConstants.UI.ButtonRole.cancel) {}
    } message: {
      Text(tradeRequestMessage)
    }
    .onChange(of: editableDescription) { _, newValue in
      if newValue.count > AppConstants.TextLimits.descriptionMaxLength {
        editableDescription = String(newValue.prefix(AppConstants.TextLimits.descriptionMaxLength))
      }
    }
  }

  /*
   主要情報をまとめたヘッダーカードを返します。
   */
  private var headerCard: some View {
    VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.section) {
      Text(teaLeaf.name)
        .font(AppConstants.UI.Typography.FontScale.detailTitle)
      Text(teaLeaf.brand)
        .font(AppConstants.UI.Typography.FontScale.detailSubtitle)
        .foregroundStyle(AppConstants.UI.BasicColor.secondary)

      HStack(spacing: AppConstants.UI.Layout.Spacing.tag) {
        tagLabel(teaLeaf.category.rawValue, tint: AppConstants.UI.BasicColor.green)
        tagLabel(teaLeaf.tradeStatus.rawValue, tint: statusColor)
      }
    }
    .padding(AppConstants.UI.Layout.Padding.cardHeader)
    .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity, alignment: AppConstants.UI.FrameAlignment.leading)
    .background(AppConstants.UI.BackgroundColor.whiteCard)
    .clipShape(AppConstants.UI.ClipShape.roundedRectangleExtraLarge)
    .shadow(color: AppConstants.UI.ShadowStyle.blackLight, radius: AppConstants.UI.Shadow.largeRadius, x: AppConstants.UI.Shadow.x, y: AppConstants.UI.Shadow.buttonOffset)
  }

  /*
   取引状態を変更するセクションを返します。
   */
  private var statusSection: some View {
    VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.section) {
      Text(AppConstants.UI.UIStrings.Detail.Sections.tradeStatus)
        .font(AppConstants.UI.Typography.FontScale.sectionTitle)

      Picker(
        AppConstants.UI.UIStrings.Labels.tradeStatus,
        selection: $teaLeaf.tradeStatus
      ) {
        ForEach(TradeStatus.allCases) { status in
          Text(status.rawValue).tag(status)
        }
      }
      .pickerStyle(AppConstants.UI.Layout.PickerSettings.segmented)
      .onChange(of: teaLeaf.tradeStatus) { _, _ in
        saveContext()
      }
    }
    .padding(AppConstants.UI.Padding.large)
    .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity, alignment: AppConstants.UI.FrameAlignment.leading)
    .background(AppConstants.UI.BackgroundColor.whiteCard)
    .clipShape(AppConstants.UI.ClipShape.roundedRectangleExtraLarge)
  }

  /*
   ワンタップで次ステータスへ進めるセクションを返します。
   */
  private var quickStatusSection: some View {
    VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.section) {
      Text(AppConstants.UI.UIStrings.Detail.Sections.quickActions)
        .font(AppConstants.UI.Typography.FontScale.sectionTitle)

      Button {
        guard let nextStatus else { return }
        
        Self.logger.debug("Quick status change from \(teaLeaf.tradeStatus.rawValue) to \(nextStatus.rawValue)")
        teaLeaf.tradeStatus = nextStatus
        saveContext()
      } label: {
        HStack {
          Image(systemName: AppConstants.UI.UIStrings.Content.arrowRightCircleFill)
          Text(quickActionTitle)
            .fontWeight(AppConstants.UI.Typography.FontWeight.semibold)
        }
        .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity)
      }
      .buttonStyle(AppConstants.UI.ButtonStyle.borderedProminent)
      .disabled(nextStatus == nil)
    }
    .padding(AppConstants.UI.Padding.large)
    .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity, alignment: AppConstants.UI.FrameAlignment.leading)
    .background(AppConstants.UI.BackgroundColor.whiteCard)
    .clipShape(AppConstants.UI.ClipShape.roundedRectangleExtraLarge)
  }

  /*
   残量や期限などの詳細情報を返します。
   */
  private var detailSection: some View {
    VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.detailSection) {
      HStack {
        Text(AppConstants.UI.UIStrings.Detail.Sections.details)
          .font(AppConstants.UI.Typography.FontScale.sectionTitle)
        Spacer()
        if isEditingDetail {
          Text(
            StringFormatter.format(
              StringFormatter.format(
                AppConstants.UI.UIStrings.Labels.characterCount,
                key: "count",
                value: editableDescription.count
              ),
              key: "max",
              value: AppConstants.TextLimits.descriptionMaxLength
            )
          )
            .font(AppConstants.UI.Typography.FontScale.footnote)
            .foregroundStyle(
              editableDescription.count >= AppConstants.TextLimits.descriptionMaxLength
                ? AppConstants.UI.BasicColor.orange
                : AppConstants.UI.BasicColor.secondary
            )
        }
      }

      if isEditingDetail {
        Stepper(
          StringFormatter.format(AppConstants.UI.UIStrings.Detail.Fields.remainingWithGrams, key: "grams", value: editableRemainingGrams),
          value: $editableRemainingGrams,
          in: AppConstants.ValidationLimits.minRemainingGrams...AppConstants.ValidationLimits.maxRemainingGrams,
          step: AppConstants.DetailUI.stepperStepGrams
        )
        .disabled(AppConstants.Defaults.UI.ButtonState.disabled)
        DatePicker(
          AppConstants.UI.UIStrings.Detail.Fields.expiry,
          selection: $editableExpiryDate,
          displayedComponents: AppConstants.UI.DatePickerSettings.dateComponents
        )
        TextField(
          AppConstants.UI.UIStrings.Labels.description,
          text: $editableDescription,
          axis: AppConstants.UI.TextFieldAxis.vertical
        )
          .lineLimit(AppConstants.UI.LineLimit.detailDescription)
      } else {
        detailRow(
          AppConstants.UI.UIStrings.Detail.Fields.remaining,
          value: "\(teaLeaf.remainingGrams)g"
        )
        detailRow(
          AppConstants.UI.UIStrings.Detail.Fields.expiry,
          value: AppConstants.DateFormatters.dateOnlyFormatter.string(from: teaLeaf.expiryDate)
        )
        detailRow(
          AppConstants.UI.UIStrings.Detail.Fields.seller,
          value: teaLeaf.owner?.username
            ?? AppConstants.UI.UIStrings.Placeholders.notSet
        )
        detailRow(
          AppConstants.UI.UIStrings.Detail.Fields.area,
          value: teaLeaf.owner?.location
            ?? AppConstants.UI.UIStrings.Placeholders.notSet
        )
        detailRow(
          AppConstants.UI.UIStrings.Detail.Fields.latitude,
          value: String(format: AppConstants.DateFormatters.NumberFormats.coordinateFormat, teaLeaf.latitude)
        )
        detailRow(
          AppConstants.UI.UIStrings.Detail.Fields.longitude,
          value: String(format: AppConstants.DateFormatters.NumberFormats.coordinateFormat, teaLeaf.longitude)
        )

        Button {
          openInMaps()
        } label: {
          HStack {
            Image(systemName: AppConstants.UI.UIStrings.Content.mapFill)
            Text(AppConstants.UI.UIStrings.Actions.openInMap)
              .fontWeight(AppConstants.UI.Typography.FontWeight.semibold)
          }
          .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity)
        }
        .buttonStyle(AppConstants.UI.ButtonStyle.borderedProminent)

        VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.medium) {
          Text(AppConstants.UI.UIStrings.Labels.description)
            .font(AppConstants.UI.Typography.FontScale.sectionSubtitle)
          Text(teaLeaf.description.isEmpty ? AppConstants.UI.UIStrings.Placeholders.descriptionEmpty : teaLeaf.description)
            .font(AppConstants.UI.Typography.FontScale.detailBody)
            .foregroundStyle(AppConstants.UI.BasicColor.secondary)
        }
      }
    }
    .padding(AppConstants.UI.Padding.large)
    .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity, alignment: AppConstants.UI.FrameAlignment.leading)
    .background(AppConstants.UI.BackgroundColor.whiteCard)
    .clipShape(AppConstants.UI.ClipShape.roundedRectangleExtraLarge)
  }

  /*
   茶葉画像を表示するセクションを返します。
   */
  private var imageSection: some View {
    Group {
      if let uiImage = TeaImageStorage.loadImage(from: teaLeaf.imagePath) {
        Self.logger.debug("Successfully loaded image for tea leaf: \(teaLeaf.name)")
        Image(uiImage: uiImage)
          .resizable()
          .aspectRatio(
            contentMode: AppConstants.UI.ImageScaling.scaledToFit
          )
          .clipShape(AppConstants.UI.ClipShape.roundedRectangleExtraLarge)
          .shadow(color: AppConstants.UI.ShadowStyle.imageOpacity, radius: AppConstants.UI.Shadow.imageRadius, x: AppConstants.UI.Shadow.x, y: AppConstants.UI.Shadow.imageOffset)
      } else {
        Self.logger.warning("\(AppConstants.LogMessages.Warnings.failedToLoadImage): \(teaLeaf.name)")
        RoundedRectangle(cornerRadius: AppConstants.UI.CornerRadius.extraLarge)
          .fill(AppConstants.UI.FillColor.gray)
          .overlay {
            VStack(spacing: AppConstants.UI.Layout.Spacing.vStack) {
              Image(systemName: AppConstants.UI.UIStrings.Content.photo)
                .font(AppConstants.UI.Typography.Font.errorImageIcon)
                .foregroundStyle(AppConstants.UI.BasicColor.secondary)
              Text(AppConstants.UI.UIStrings.Placeholders.imageLoadError)
                .font(AppConstants.UI.Typography.FontScale.cardBody)
                .foregroundStyle(AppConstants.UI.BasicColor.secondary)
            }
          }
          .frame(height: AppConstants.UI.Frame.imageErrorHeight)
      }
    }
  }

  /*
   取引リクエストセクションを返します。
   */
  private var tradeRequestSection: some View {
    VStack(alignment: AppConstants.UI.VStackAlignment.leading, spacing: AppConstants.UI.Layout.Spacing.section) {
      Text(AppConstants.UI.UIStrings.Detail.Sections.tradeRequest)
        .font(AppConstants.UI.Typography.FontScale.sectionTitle)

      if teaLeaf.tradeStatus == .available {
        Button {
          submitTradeRequest()
        } label: {
          HStack {
            Image(systemName: AppConstants.UI.UIStrings.Content.envelopeFill)
            Text(AppConstants.UI.UIStrings.Actions.submitTradeRequest)
              .fontWeight(AppConstants.UI.Typography.FontWeight.semibold)
          }
          .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity)
        }
        .buttonStyle(AppConstants.UI.ButtonStyle.borderedProminent)
        .tint(AppConstants.UI.TintColor.blue)
      } else {
        HStack {
          Image(systemName: AppConstants.UI.UIStrings.Content.infoCircleFill)
          Text(teaLeaf.tradeStatus == .pending ? AppConstants.UI.Alerts.Messages.tradeRequestUnavailable : AppConstants.UI.Alerts.Messages.tradeCompleted)
            .font(AppConstants.UI.Typography.FontScale.statusBody)
        }
        .foregroundStyle(AppConstants.UI.BasicColor.secondary)
        .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity, alignment: AppConstants.UI.FrameAlignment.leading)
        .padding(AppConstants.UI.Edge.vertical, AppConstants.UI.Padding.verticalMedium)
      }
    }
    .padding(AppConstants.UI.Padding.large)
    .frame(maxWidth: AppConstants.UI.FrameAlignment.maxWidthInfinity, alignment: AppConstants.UI.FrameAlignment.leading)
    .background(AppConstants.UI.BackgroundColor.whiteCard)
    .clipShape(AppConstants.UI.ClipShape.roundedRectangleExtraLarge)
  }

  /*
   ステータスに応じた色を返します。
   */
  private var statusColor: Color {
    switch teaLeaf.tradeStatus {
    case .available:
      return AppConstants.UI.BasicColor.green
    case .pending:
      return AppConstants.UI.BasicColor.orange
    case .completed:
      return AppConstants.UI.BasicColor.gray
    }
  }

  /*
   現在のステータスから遷移可能な次ステータスを返します。
   */
  private var nextStatus: TradeStatus? {
    switch teaLeaf.tradeStatus {
    case .available:
      return .pending
    case .pending:
      return .completed
    case .completed:
      return nil
    }
  }

  /*
   クイック操作ボタンに表示する文言を返します。
   */
  private var quickActionTitle: String {
    switch teaLeaf.tradeStatus {
    case .available:
      return AppConstants.UI.UIStrings.Detail.QuickActions.moveToPending
    case .pending:
      return AppConstants.UI.UIStrings.Detail.QuickActions.moveToCompleted
    case .completed:
      return AppConstants.UI.UIStrings.Detail.QuickActions.alreadyCompleted
    }
  }

  /*
   タグ風ラベルを返します。
   */
  private func tagLabel(_ text: String, tint: Color) -> some View {
    Text(text)
      .font(AppConstants.UI.Typography.FontScale.tagLabel)
      .foregroundStyle(tint)
      .padding(AppConstants.UI.Edge.horizontal, AppConstants.UI.Padding.badgeHorizontal)
      .padding(AppConstants.UI.Edge.vertical, AppConstants.UI.Padding.badgeVertical)
      .background(tint.opacity(AppConstants.UI.Opacity.badgeBackground))
      .clipShape(AppConstants.UI.ClipShape.capsule)
  }

  /*
   タイトルと値の行を返します。
   */
  private func detailRow(_ title: String, value: String) -> some View {
    HStack {
      Text(title)
        .font(AppConstants.UI.Typography.FontScale.statusTitle)
      Spacer()
      Text(value)
        .font(AppConstants.UI.Typography.FontScale.statusBody)
        .foregroundStyle(AppConstants.UI.BasicColor.secondary)
    }
  }

  /*
   コンテキスト保存を実行します。
   */
  private func saveContext() {
    do {
      try modelContext.save()
      Self.logger.debug("Successfully saved context")
    } catch {
      Self.logger.error("Failed to save context: \(error.localizedDescription)")
      saveErrorMessage =
        AppConstants.UI.UIStrings.Detail.SaveErrors.detailSaveFailed
      isShowingSaveError = true
    }
  }

  /*
   詳細情報の編集状態を開始します。
   */
  private func startEditingDetail() {
    Self.logger.debug("Starting detail editing for tea leaf: \(teaLeaf.name)")
    editableRemainingGrams = teaLeaf.remainingGrams
    editableExpiryDate = teaLeaf.expiryDate
    editableDescription = teaLeaf.description
    isEditingDetail = true
  }

  /*
   詳細情報編集を破棄して表示モードへ戻します。
   */
  private func cancelEditingDetail() {
    Self.logger.debug("Cancelling detail editing")
    isEditingDetail = false
  }

  /*
   編集内容をモデルへ反映して保存します。
   */
  private func commitDetailEdits() {
    Self.logger.debug("Committing detail edits for tea leaf: \(teaLeaf.name)")
    teaLeaf.remainingGrams = editableRemainingGrams
    teaLeaf.expiryDate = editableExpiryDate
    teaLeaf.description = editableDescription
    do {
      try modelContext.save()
      isEditingDetail = false
      Self.logger.debug("Successfully committed detail edits")
    } catch {
      Self.logger.error("Failed to commit detail edits: \(error.localizedDescription)")
      saveErrorMessage =
        AppConstants.UI.UIStrings.Detail.SaveErrors.detailSaveFailed
      isShowingSaveError = true
    }
  }

  /*
   取引リクエストを送信します。
   */
  private func submitTradeRequest() {
    Self.logger.debug("Submitting trade request for tea leaf: \(teaLeaf.name)")
    let currentUser = CurrentUserManager.fetchCurrentUser(
      modelContext: modelContext,
      storedUserId: currentUserId
    ) ?? users.first
    
    guard let currentUser else {
      Self.logger.warning("Cannot submit trade request: \(AppConstants.LogMessages.Warnings.currentUserNotFound)")
      tradeRequestMessage = AppConstants.UI.Alerts.Messages.userDataNotFound
      isShowingTradeRequestAlert = true
      return
    }
    
    guard let owner = teaLeaf.owner else {
      Self.logger.warning("Cannot submit trade request: \(AppConstants.LogMessages.Warnings.ownerNotFound)")
      tradeRequestMessage = AppConstants.UI.Alerts.Messages.ownerDataNotFound
      isShowingTradeRequestAlert = true
      return
    }
    
    // 自分自身の茶葉にはリクエストできない
    if currentUser.id == owner.id {
      Self.logger.debug("Cannot submit trade request: user cannot request their own listing")
      tradeRequestMessage =
        AppConstants.UI.UIStrings.Detail.TradeMessages.ownListing
      isShowingTradeRequestAlert = true
      return
    }
    
    let trade = Trade(
      teaLeaf: teaLeaf,
      requester: currentUser,
      owner: owner,
      status: .pending
    )
    
    modelContext.insert(trade)
    
    do {
      try modelContext.save()
      teaLeaf.tradeStatus = .pending
      try modelContext.save()
      tradeRequestMessage = AppConstants.UI.UIStrings.Detail.TradeMessages.sent
      isShowingTradeRequestAlert = true
      Self.logger.debug("Successfully submitted trade request")
    } catch {
      Self.logger.error("Failed to submit trade request: \(error.localizedDescription)")
      tradeRequestMessage =
        AppConstants.UI.UIStrings.Detail.TradeMessages.sendFailed
      isShowingTradeRequestAlert = true
    }
  }

  /*
   Apple Mapsで茶葉の位置情報を開きます。
   */
  private func openInMaps() {
    Self.logger.debug("Opening tea leaf location in Maps: \(teaLeaf.name)")
    let coordinate = CLLocationCoordinate2D(
      latitude: teaLeaf.latitude,
      longitude: teaLeaf.longitude
    )
    let placemark = MKPlacemark(coordinate: coordinate)
    let mapItem = MKMapItem(placemark: placemark)
    mapItem.name = teaLeaf.name
    mapItem.openInMaps()
  }
}

#Preview {
  NavigationStack {
    TeaLeafDetailView(teaLeaf: PreviewContainer.sampleTeaLeaves[AppConstants.Defaults.UI.defaultIndex])
  }
  .modelContainer(PreviewContainer.shared)
}
