//
//  ZHHRadioButton.swift
//  ZHHRadioButton
//
//  Created by 桃色三岁 on 04/20/2025.
//  Copyright (c) 2025 桃色三岁. All rights reserved.
//

import UIKit

/// 高度可定制的单选 / 多选按钮；通过 `otherButtons` 组成互斥组。
///
/// - 统一走 `UIButton.Configuration`（iOS 15+）
/// - 自定义图标请用 `iconImage` / `iconImageSelected` / `iconImageIndeterminate`（不要依赖 `setImage`）
/// - 三态：`isSelected` 与 `isIndeterminate` 互斥；半选在树形全选 / 父节点场景更有意义
/// - 默认 `touchAreaInsets` 外扩约 8pt，便于小图标命中
/// - 选中标题色默认跟随 `indicatorColor`；若调用 `setTitleColor(_:for: .selected)` 则改用显式颜色
@objcMembers
open class ZHHRadioButton: UIButton {

    // MARK: - Group（由 ZHHRadioButtonGroup 持有弱引用成员）

    /// 共享互斥组；按钮强引用 Group，Group 弱引用按钮
    var radioGroup: ZHHRadioButtonGroup?
    /// 组属性广播期间为 `true`，用于抑制再次向外同步
    var groupModifying = false

    // MARK: - Private state

    /// 逻辑标题缓存（仅图模式界面不展示，但仍可读取）
    private var storedTitle: String?
    /// 各态背景图缓存（Configuration 下保证 `setBackgroundImage` 可回读）
    private var storedBackgroundImages: [UInt: UIImage] = [:]
    /// 是否通过 `setTitleColor(_:for: .selected)` 显式设置过选中标题色
    private var hasExplicitSelectedTitleColor = false
    /// 开启多选前的 `isIconSquare`，关闭多选后用于恢复
    private var iconSquareBeforeMultiple: Bool?
    /// 未选中图标渲染缓存
    private var cachedNormalIcon: UIImage?
    /// 选中图标渲染缓存
    private var cachedSelectedIcon: UIImage?
    /// 半选图标渲染缓存
    private var cachedIndeterminateIcon: UIImage?

    /// 默认图标尺寸
    private let defaultIconSize = CGSize(width: 15, height: 15)
    /// 默认图文间距
    private let defaultMarginWidth: CGFloat = 5
    /// 默认选中动画时长
    private let defaultAnimationDuration: CFTimeInterval = 0.3
    /// 默认标题字体
    private let defaultTitleFont = UIFont.systemFont(ofSize: 17)
    /// 禁用态内容透明度
    private let disabledAlpha: CGFloat = 0.4

    // MARK: - 布局配置

    /// 图标点大小，默认 `15`（自定义图强制缩放到该值；SF Symbol 按点大小生成）
    open var iconSize: CGSize = CGSize(width: 15, height: 15) {
        didSet {
            guard oldValue != iconSize else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 未选中图标颜色；默认跟随标题色
    open var iconColor: UIColor? {
        didSet {
            guard oldValue != iconColor else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 选中图标颜色；默认跟随 `iconColor` / 标题色。选中标题色默认也跟随此值。
    open var indicatorColor: UIColor? {
        didSet {
            guard oldValue != indicatorColor else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 图标与文本间距（对应 Configuration 的 `imagePadding`），默认 `5`
    open var marginWidth: CGFloat = 5 {
        didSet {
            guard oldValue != marginWidth else { return }
            setNeedsUpdateConfiguration()
        }
    }

    /// 内容相对按钮边缘的内边距（对应 Configuration 的 `contentInsets`），默认 `.zero`
    open var contentInsets: NSDirectionalEdgeInsets = .zero {
        didSet {
            guard oldValue != contentInsets else { return }
            setNeedsUpdateConfiguration()
        }
    }

    /// 圆角半径。走 Configuration 的 `.fixed` 圆角，避免系统动态圆角覆盖 `layer.cornerRadius`
    open var cornerRadius: CGFloat = 0 {
        didSet {
            guard oldValue != cornerRadius else { return }
            layer.cornerRadius = cornerRadius
            setNeedsUpdateConfiguration()
        }
    }

    /// 图文内容布局，默认 `.leading`
    open var contentLayout: ZHHRadioButtonContentLayout = .leading {
        didSet {
            guard oldValue != contentLayout else { return }
            setNeedsUpdateConfiguration()
        }
    }

    /// 是否使用方形图标，默认 `false`（圆形）。开启多选时会暂存并自动改为 `true`，关闭多选后恢复。
    open var isIconSquare: Bool = false {
        didSet {
            guard oldValue != isIconSquare else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 标题字体；基于 Configuration，勿依赖 `titleLabel?.font`
    open var titleFont: UIFont? {
        didSet {
            guard oldValue != titleFont else { return }
            setNeedsUpdateConfiguration()
        }
    }

    /// 自定义未选中图标；为 `nil` 时使用系统 SF Symbol
    open var iconImage: UIImage? {
        didSet {
            guard oldValue !== iconImage else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 自定义选中图标；为 `nil` 时使用系统 SF Symbol
    open var iconImageSelected: UIImage? {
        didSet {
            guard oldValue !== iconImageSelected else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 自定义半选图标；为 `nil` 时使用系统 SF Symbol（`minus.square.fill` / `minus.circle.fill`）
    open var iconImageIndeterminate: UIImage? {
        didSet {
            guard oldValue !== iconImageIndeterminate else { return }
            invalidateIconCache()
            setNeedsUpdateConfiguration()
        }
    }

    /// 半选（indeterminate）；与 `isSelected` 互斥。树形全选 / 父节点部分子项选中时使用；多选模式下更有意义。
    open var isIndeterminate: Bool = false {
        didSet {
            guard oldValue != isIndeterminate else { return }
            // 半选与选中互斥：清 selected 时绕过 setter，避免再把半选清掉
            if isIndeterminate, super.isSelected {
                super.isSelected = false
            }
            updateSelectionVisual()
            updateAccessibility()
        }
    }

    /// 点击热区相对 `bounds` 的外扩，默认四边各 `8`；设为 `.zero` 可关闭
    open var touchAreaInsets = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)

    /// 是否允许多选，默认 `false`；组内会同步。开启后自动使用方形勾选框，关闭后恢复原形状。
    open var isMultipleSelectionEnabled: Bool = false {
        didSet {
            guard oldValue != isMultipleSelectionEnabled else { return }
            updateMultipleSelectionSideEffects()
            broadcastGroupProperty(\.isMultipleSelectionEnabled, value: isMultipleSelectionEnabled)
        }
    }

    /// 选中切换动画时长（秒），默认 `0.3`；`0` 关闭；组内会同步
    open var animationDuration: CFTimeInterval = 0.3 {
        didSet {
            guard oldValue != animationDuration else { return }
            broadcastGroupProperty(\.animationDuration, value: animationDuration)
        }
    }

    /// 选中时标题色是否跟随 `indicatorColor`（未单独 `setTitleColor` 选中态时默认 `true`）
    open var selectedTitleFollowsIndicator: Bool = true {
        didSet {
            guard oldValue != selectedTitleFollowsIndicator else { return }
            setNeedsUpdateConfiguration()
        }
    }

    /// 是否随系统动态字体缩放 `titleFont`，默认 `false`
    open var adjustsTitleFontForContentSizeCategory: Bool = false {
        didSet {
            guard oldValue != adjustsTitleFontForContentSizeCategory else { return }
            setNeedsUpdateConfiguration()
        }
    }

    // MARK: - Init

    /// 使用 frame 初始化，并完成 Configuration / 点击手势等基础配置
    public override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    /// 从 Interface Builder / 归档初始化
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    /// 统一完成默认值、Configuration、无障碍与点击回调挂载
    private func commonInit() {
        // 默认尺寸 / 间距 / 动画
        iconSize = defaultIconSize
        marginWidth = defaultMarginWidth
        animationDuration = defaultAnimationDuration
        titleLabel?.numberOfLines = 2
        isAccessibilityElement = true
        accessibilityTraits = .button

        // 透明背景的 plain Configuration，后续由 handler 填充图文
        var config = UIButton.Configuration.plain()
        config.contentInsets = contentInsets
        config.baseBackgroundColor = .clear
        config.background.backgroundColor = .clear
        configuration = config

        // 禁用系统「点击即切换选中」，改由自身 touchUpInside 处理
        changesSelectionAsPrimaryAction = false
        configurationUpdateHandler = { [weak self] button in
            self?.refreshConfiguration(for: button)
        }
        addTarget(self, action: #selector(touchUpInsideAction), for: .touchUpInside)
        setNeedsUpdateConfiguration()
    }

    // MARK: - Selection / 状态同步

    /// 选中态；变更时刷新视觉、无障碍，并在单选模式下取消组内其他选中。设为 `true` 时会清掉半选。
    open override var isSelected: Bool {
        get { super.isSelected }
        set {
            guard newValue != isSelected else { return }
            // 选中与半选互斥
            if newValue, isIndeterminate {
                isIndeterminate = false
            }
            super.isSelected = newValue
            updateSelectionVisual()
            updateAccessibility()
            if !isMultipleSelectionEnabled, newValue {
                deselectOtherButtons()
            }
        }
    }

    /// 扩大点击热区；`touchAreaInsets` 为相对 bounds 向外扩展的边距
    open override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard isUserInteractionEnabled, !isHidden, alpha >= 0.01 else { return false }
        let expanded = bounds.inset(by: UIEdgeInsets(
            top: -touchAreaInsets.top,
            left: -touchAreaInsets.left,
            bottom: -touchAreaInsets.bottom,
            right: -touchAreaInsets.right
        ))
        return expanded.contains(point)
    }

    /// 启用态；变更时刷新 Configuration（含禁用透明度）
    open override var isEnabled: Bool {
        get { super.isEnabled }
        set {
            guard newValue != isEnabled else { return }
            super.isEnabled = newValue
            setNeedsUpdateConfiguration()
        }
    }

    /// 设置标题；同步写入 `storedTitle` 并刷新 Configuration / 无障碍
    open override func setTitle(_ title: String?, for state: UIControl.State) {
        if state.contains(.normal) || state.isEmpty {
            storedTitle = title
        }
        super.setTitle(title, for: state)
        updateAccessibility()
        setNeedsUpdateConfiguration()
    }

    /// 读取标题；优先返回 `storedTitle`，保证仅图模式仍可读
    open override func title(for state: UIControl.State) -> String? {
        if state.contains(.normal) || state.isEmpty {
            return storedTitle ?? super.title(for: state)
        }
        return super.title(for: state)
    }

    /// 设置标题色；若设置了选中态颜色则关闭「跟随 indicator」
    open override func setTitleColor(_ color: UIColor?, for state: UIControl.State) {
        if state.contains(.selected) {
            hasExplicitSelectedTitleColor = (color != nil)
            selectedTitleFollowsIndicator = (color == nil)
        }
        super.setTitleColor(color, for: state)
        setNeedsUpdateConfiguration()
    }

    /// 自定义图标请使用 `iconImage` / `iconImageSelected`。
    /// `setImage` 仅触发刷新，不会写入上述属性，避免双通道互相覆盖。
    open override func setImage(_ image: UIImage?, for state: UIControl.State) {
        super.setImage(image, for: state)
        setNeedsUpdateConfiguration()
    }

    /// 同步 `setBackgroundImage` 到 Configuration，支持纯色背景图等写法
    open override func setBackgroundImage(_ image: UIImage?, for state: UIControl.State) {
        super.setBackgroundImage(image, for: state)
        let key = state.rawValue
        if let image {
            storedBackgroundImages[key] = image
        } else {
            storedBackgroundImages.removeValue(forKey: key)
        }
        setNeedsUpdateConfiguration()
    }

    /// 高亮变化时刷新，以便切换 normal / highlighted 背景图
    open override var isHighlighted: Bool {
        get { super.isHighlighted }
        set {
            guard newValue != isHighlighted else { return }
            super.isHighlighted = newValue
            setNeedsUpdateConfiguration()
        }
    }

    /// 深浅色或动态字体变化时清空图标缓存并刷新
    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection)
            || traitCollection.preferredContentSizeCategory != previousTraitCollection?.preferredContentSizeCategory
        else { return }
        invalidateIconCache()
        setNeedsUpdateConfiguration()
    }

    // MARK: - Private · Group sync

    /// 多选开关的附带效果：暂存/恢复方框形态，并刷新图标
    private func updateMultipleSelectionSideEffects() {
        if isMultipleSelectionEnabled {
            // 首次开启多选时记下原形状，便于关闭后还原
            if iconSquareBeforeMultiple == nil {
                iconSquareBeforeMultiple = isIconSquare
            }
            isIconSquare = true
        } else if let previous = iconSquareBeforeMultiple {
            // 关闭多选：恢复开启前的圆形/方形设置
            isIconSquare = previous
            iconSquareBeforeMultiple = nil
        }
        invalidateIconCache()
        setNeedsUpdateConfiguration()
    }

    /// 将属性变更广播给同组其他成员
    /// - Parameters:
    ///   - keyPath: 要同步的属性
    ///   - value: 新值
    private func broadcastGroupProperty<T>(
        _ keyPath: ReferenceWritableKeyPath<ZHHRadioButton, T>,
        value: T
    ) {
        guard !groupModifying else { return }
        radioGroup?.broadcast(keyPath, value: value, from: self)
    }

    /// 点击回调：半选先升为全选；多选切换选中，单选则选中自身
    @objc private func touchUpInsideAction() {
        // 半选 → 全选（清半选由 isSelected setter 负责）
        if isIndeterminate {
            isSelected = true
            return
        }

        if isMultipleSelectionEnabled {
            isSelected.toggle()
        } else {
            isSelected = true
        }
    }

    // MARK: - Private · Configuration

    /// 按动画配置刷新选中视觉；无 `imageView` 或时长为 0 时直接更新 Configuration
    private func updateSelectionVisual() {
        guard animationDuration > 0, contentLayout.showsImage, let imageView else {
            updateConfiguration()
            return
        }
        UIView.transition(
            with: imageView,
            duration: animationDuration,
            options: [.transitionCrossDissolve, .allowUserInteraction]
        ) {
            self.updateConfiguration()
        }
    }

    /// `configurationUpdateHandler` 入口：按当前状态写入完整 Configuration
    /// - Parameter button: 触发刷新的按钮实例
    private func refreshConfiguration(for button: UIButton) {
        var config = button.configuration ?? .plain()

        // 布局：图文相对位置、间距、对齐
        config.imagePlacement = contentLayout.configurationEdge
        config.imagePadding = marginWidth
        config.contentInsets = contentInsets
        config.titleAlignment = contentLayout.titleAlignment
        config.baseBackgroundColor = .clear
        // 固定圆角，防止 Configuration 默认动态圆角（约 height/2）覆盖业务设置
        config.cornerStyle = .fixed
        config.background.cornerRadius = cornerRadius

        // 背景图优先（如 UIImage(color:) + setBackgroundImage）；否则透明底
        if let backgroundImage = resolvedBackgroundImage(for: button) {
            config.background.image = backgroundImage
            config.background.backgroundColor = nil
        } else {
            config.background.image = nil
            config.background.backgroundColor = .clear
        }

        // 标题色在禁用时降透明度
        let titleColor = resolvedTitleColor(for: button).withAlphaComponent(button.isEnabled ? 1 : disabledAlpha)
        let font = resolvedTitleFont()

        // 标题：仅图模式清空；否则写入普通 title + attributedTitle（字体/颜色）
        if contentLayout.showsTitle {
            let title = storedTitle ?? button.title(for: .normal) ?? ""
            config.title = title
            var attributed = AttributedString(title)
            attributed.font = font
            attributed.foregroundColor = titleColor
            config.attributedTitle = attributed
        } else {
            config.attributedTitle = nil
            config.title = nil
        }

        // 图标：仅文模式清空；禁用时对位图再压一层透明度
        if contentLayout.showsImage {
            let radio = button as? ZHHRadioButton
            let icon = resolvedIcon(
                selected: button.isSelected,
                indeterminate: radio?.isIndeterminate ?? false
            )
            config.image = button.isEnabled ? icon : icon.flatMap { imageByApplyingAlpha(disabledAlpha, to: $0) }
        } else {
            config.image = nil
        }

        button.configuration = config
        // UIView.backgroundColor 依赖 layer 圆角；Configuration 赋值后可能改写 layer，再写回一次
        button.layer.cornerRadius = cornerRadius
    }

    /// 按当前态解析背景图：highlighted / selected 回落到 normal
    private func resolvedBackgroundImage(for button: UIButton) -> UIImage? {
        let stored = (button as? ZHHRadioButton)?.storedBackgroundImages
        func image(for state: UIControl.State) -> UIImage? {
            stored?[state.rawValue] ?? button.backgroundImage(for: state)
        }
        if button.isHighlighted {
            return image(for: .highlighted) ?? image(for: .normal)
        }
        if button.isSelected {
            return image(for: .selected) ?? image(for: .normal)
        }
        return image(for: .normal)
    }

    /// 解析最终标题字体（可选跟随 Dynamic Type）
    private func resolvedTitleFont() -> UIFont {
        let base = titleFont ?? defaultTitleFont
        guard adjustsTitleFontForContentSizeCategory else { return base }
        return UIFontMetrics(forTextStyle: .body).scaledFont(for: base)
    }

    /// 按选中态与「跟随 indicator」策略解析标题颜色
    /// - Parameter button: 当前按钮
    private func resolvedTitleColor(for button: UIButton) -> UIColor {
        if button.isSelected {
            // 未显式设选中色时，优先跟 indicator / icon 色
            if selectedTitleFollowsIndicator, !hasExplicitSelectedTitleColor {
                return indicatorColor
                    ?? iconColor
                    ?? button.titleColor(for: .normal)
                    ?? .label
            }
            // 业务已设 selected 色：按状态色回落
            return button.titleColor(for: [.selected, .highlighted])
                ?? button.titleColor(for: .selected)
                ?? indicatorColor
                ?? iconColor
                ?? button.titleColor(for: .normal)
                ?? .label
        }
        // 未选中：当前态 → normal → label
        return button.titleColor(for: button.state)
            ?? button.titleColor(for: .normal)
            ?? .label
    }

    /// 获取未选中 / 选中 / 半选图标（优先读缓存）
    /// - Parameters:
    ///   - selected: 是否选中态
    ///   - indeterminate: 是否半选态（优先于 selected）
    private func resolvedIcon(selected: Bool, indeterminate: Bool) -> UIImage? {
        // 半选优先于选中
        if indeterminate {
            if let cachedIndeterminateIcon { return cachedIndeterminateIcon }
            let image = buildIcon(selected: false, indeterminate: true)
            cachedIndeterminateIcon = image
            return image
        }
        if selected {
            if let cachedSelectedIcon { return cachedSelectedIcon }
            let image = buildIcon(selected: true, indeterminate: false)
            cachedSelectedIcon = image
            return image
        }
        if let cachedNormalIcon { return cachedNormalIcon }
        let image = buildIcon(selected: false, indeterminate: false)
        cachedNormalIcon = image
        return image
    }

    /// 构建图标：自定义图与 SF Symbol 均缩放到 `iconSize`，避免 Symbol 光学边距导致偏大
    /// - Parameters:
    ///   - selected: 是否选中态
    ///   - indeterminate: 是否半选态
    private func buildIcon(selected: Bool, indeterminate: Bool) -> UIImage? {
        let source: UIImage?
        if indeterminate, let iconImageIndeterminate {
            source = iconImageIndeterminate
        } else if selected, let iconImageSelected {
            source = iconImageSelected
        } else if !selected, !indeterminate, let iconImage {
            source = iconImage
        } else {
            // SF Symbol 的 image.size 通常大于 pointSize（含光学边距），必须再约束到 iconSize
            source = makeSystemIcon(selected: selected, indeterminate: indeterminate)
        }
        guard let source else { return nil }
        return scaledToIconSize(source).withRenderingMode(.alwaysOriginal)
    }

    /// 清空未选中 / 选中 / 半选图标缓存
    private func invalidateIconCache() {
        cachedNormalIcon = nil
        cachedSelectedIcon = nil
        cachedIndeterminateIcon = nil
    }

    /// 同步 VoiceOver：按钮特性、选中 trait、半选 value 与标签文案
    private func updateAccessibility() {
        var traits: UIAccessibilityTraits = .button
        if isSelected { traits.insert(.selected) }
        accessibilityTraits = traits
        accessibilityLabel = storedTitle
        accessibilityValue = isIndeterminate ? "半选" : nil
    }

    /// 将自定义图标居中等比绘制到 `iconSize` 画布，保证选中切换不跳动
    /// - Parameter image: 原始图片
    private func scaledToIconSize(_ image: UIImage) -> UIImage {
        let target = CGSize(width: max(iconSize.width, 1), height: max(iconSize.height, 1))
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = traitCollection.displayScale
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { _ in
            let imageSize = image.size
            guard imageSize.width > 0, imageSize.height > 0 else { return }
            // 等比缩放后居中绘制到固定画布
            let scale = min(target.width / imageSize.width, target.height / imageSize.height)
            let drawSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
            let origin = CGPoint(
                x: (target.width - drawSize.width) * 0.5,
                y: (target.height - drawSize.height) * 0.5
            )
            image.draw(in: CGRect(origin: origin, size: drawSize))
        }
    }

    /// 生成带透明度的图片副本（用于禁用态）
    /// - Parameters:
    ///   - alpha: 透明度
    ///   - image: 原图
    private func imageByApplyingAlpha(_ alpha: CGFloat, to image: UIImage) -> UIImage {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = image.scale
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size), blendMode: .normal, alpha: alpha)
        }.withRenderingMode(.alwaysOriginal)
    }

    /// 使用 SF Symbol 生成默认圆形/方形指示器图标
    /// - Parameters:
    ///   - selected: 是否选中态
    ///   - indeterminate: 是否半选态
    private func makeSystemIcon(selected: Bool, indeterminate: Bool) -> UIImage? {
        // 半选用减号；否则单选圆 / 多选方，选中用 filled
        let symbolName: String
        if indeterminate {
            symbolName = isIconSquare ? "minus.square.fill" : "minus.circle.fill"
        } else if isIconSquare {
            symbolName = selected ? "checkmark.square.fill" : "square"
        } else {
            symbolName = selected ? "circle.inset.filled" : "circle"
        }

        let pointSize = max(iconSize.width, iconSize.height)
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        guard let symbol = UIImage(systemName: symbolName, withConfiguration: symbolConfig) else {
            return nil
        }

        // 选中 / 半选优先 indicatorColor，未选中优先 iconColor
        let usesIndicator = selected || indeterminate
        let color = usesIndicator
            ? (indicatorColor ?? iconColor ?? .systemBlue)
            : (iconColor ?? titleColor(for: .normal) ?? .label)

        return symbol.withTintColor(color, renderingMode: .alwaysOriginal)
    }
}
