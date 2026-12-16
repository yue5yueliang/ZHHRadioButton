//
//  ViewController.swift
//  ZHHRadioButton
//
//  Created by 桃色三岁 on 04/20/2025.
//  Copyright (c) 2025 桃色三岁. All rights reserved.
//

import UIKit
import ZHHRadioButton

/// ZHHRadioButton 示例页：左右选项组 + 单/多选开关 + 内容布局演示
final class ViewController: UIViewController {

    // MARK: - ViewModel

    private let viewModel = ViewModel()

    // MARK: - 视图

    /// 整页滚动容器
    private let scrollView = UIScrollView()
    /// 纵向内容栈（标题、开关、选项、布局网格等）
    private let contentStackView = UIStackView()

    /// 单选 / 多选切换开关（同时作用于左右两组）
    private let modeSwitch = UISwitch()
    /// 开关旁说明文案
    private let modeCaptionLabel = UILabel()
    /// 左右选项组当前选中结果
    private let optionResultLabel = UILabel()
    /// 半选树当前结果
    private let treeResultLabel = UILabel()
    /// 内容布局组当前选中结果
    private let layoutResultLabel = UILabel()

    // MARK: - 按钮组

    /// 左侧水果组（前两项在建列时会套自定义图标）
    private lazy var leftRadioButtons: [ZHHRadioButton] = viewModel.leftTitles.map {
        makeRadioButton(title: $0, layout: .leading)
    }

    /// 右侧语言组：纯色背景图 + 圆角 + 内边距
    private lazy var rightRadioButtons: [ZHHRadioButton] = viewModel.rightTitles.map {
        let button = makeRadioButton(title: $0, layout: .leading)
        // 参照 setBackgroundImage(UIImage(color:), for:)，不用 backgroundColor
        button.setBackgroundImage(UIImage(color: .secondarySystemBackground), for: .normal)
        button.setBackgroundImage(UIImage(color: .tertiarySystemFill), for: .highlighted)
        button.cornerRadius = 8
        button.clipsToBounds = true
        button.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 12)
        return button
    }

    /// 树形半选：父节点（多选方框 + 默认热区外扩）
    private lazy var treeParentButton: ZHHRadioButton = {
        let button = makeRadioButton(title: viewModel.treeParentTitle, layout: .leading)
        button.isMultipleSelectionEnabled = true
        button.titleFont = .systemFont(ofSize: 15, weight: .semibold)
        return button
    }()

    /// 树形半选：子项（多选；初始勾选一项以展示父节点半选）
    private lazy var treeChildButtons: [ZHHRadioButton] = viewModel.treeChildTitles.map {
        let button = makeRadioButton(title: $0, layout: .leading)
        button.isMultipleSelectionEnabled = true
        return button
    }

    /// 内容布局演示组：通栏卡片样式，图文居中
    private lazy var layoutRadioButtons: [ZHHRadioButton] = viewModel.layoutItems.map {
        let button = makeRadioButton(title: $0.title, layout: $0.layout)
        button.backgroundColor = .secondarySystemBackground
        button.clipsToBounds = true
        button.cornerRadius = 10
        button.contentHorizontalAlignment = .center
        button.contentVerticalAlignment = .center
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true
        return button
    }

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        configure()
        setupSubviews()
        setupConstraints()
        bindViewModel()
    }

    // MARK: - 配置 / 布局

    /// 基础配置（标题、背景、分组）
    private func configure() {
        title = viewModel.navigationTitle
        view.backgroundColor = .systemBackground
        configureRadioGroups()
    }

    /// 添加子视图
    private func setupSubviews() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.axis = .vertical
        contentStackView.spacing = 12
        contentStackView.alignment = .fill
        contentStackView.isLayoutMarginsRelativeArrangement = true
        contentStackView.layoutMargins = UIEdgeInsets(top: 20, left: 20, bottom: 32, right: 20)
        contentStackView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(contentStackView)

        // 上半：单/多选开关 + 左右选项组
        contentStackView.addArrangedSubview(sectionTitleLabel(viewModel.optionsSectionTitle))
        contentStackView.addArrangedSubview(makeModeRowStackView())
        contentStackView.addArrangedSubview(makeOptionsRowStackView())
        configureResultLabel(optionResultLabel)
        contentStackView.addArrangedSubview(optionResultLabel)

        // 中段：半选父节点 + 子项（热区默认外扩约 8pt）
        contentStackView.setCustomSpacing(28, after: optionResultLabel)
        contentStackView.addArrangedSubview(sectionTitleLabel(viewModel.treeSectionTitle))
        contentStackView.addArrangedSubview(makeTreeSectionStackView())
        configureResultLabel(treeResultLabel)
        contentStackView.addArrangedSubview(treeResultLabel)

        // 下半：六种 contentLayout 网格
        contentStackView.setCustomSpacing(28, after: treeResultLabel)
        contentStackView.addArrangedSubview(sectionTitleLabel(viewModel.layoutSectionTitle))
        contentStackView.addArrangedSubview(makeLayoutGridStackView())
        configureResultLabel(layoutResultLabel)
        contentStackView.addArrangedSubview(layoutResultLabel)
    }

    /// 设置约束
    private func setupConstraints() {
        // ScrollView 铺满安全区；内容栈宽度与可视区域一致，高度随内容增长
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentStackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentStackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentStackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentStackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])
    }

    /// 将 ViewModel 状态同步到界面文案
    private func bindViewModel() {
        updateModeCaptionLabel()
        updateResultLabels()
    }

    /// 左右两组并排：每列各占一半宽度，列内按钮按内容宽度左对齐
    private func makeOptionsRowStackView() -> UIStackView {
        let rowStackView = UIStackView()
        rowStackView.axis = .horizontal
        rowStackView.alignment = .top
        rowStackView.distribution = .fillEqually
        rowStackView.spacing = 24

        rowStackView.addArrangedSubview(
            makeGroupColumnStackView(
                title: viewModel.leftColumnTitle,
                buttons: leftRadioButtons,
                customImageCount: viewModel.leftCustomImageCount
            )
        )
        rowStackView.addArrangedSubview(
            makeGroupColumnStackView(
                title: viewModel.rightColumnTitle,
                buttons: rightRadioButtons,
                customImageCount: 0
            )
        )
        return rowStackView
    }

    /// 单列选项容器（列标题 + 按钮列表）
    /// - Parameters:
    ///   - title: 列标题，如「水果」「语言」
    ///   - buttons: 该列的单选按钮
    ///   - customImageCount: 前 N 个使用自定义图标；`0` 表示全部 SF Symbol
    private func makeGroupColumnStackView(title: String, buttons: [ZHHRadioButton], customImageCount: Int) -> UIStackView {
        let columnStackView = UIStackView()
        columnStackView.axis = .vertical
        columnStackView.alignment = .leading
        columnStackView.spacing = 10

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        titleLabel.textColor = .secondaryLabel
        columnStackView.addArrangedSubview(titleLabel)

        // 列表单独一层，便于统一 spacing
        let listStackView = UIStackView()
        listStackView.axis = .vertical
        listStackView.alignment = .leading
        listStackView.spacing = 12
        buttons.forEach(listStackView.addArrangedSubview)
        columnStackView.addArrangedSubview(listStackView)

        if customImageCount > 0 {
            applyCustomRadioImages(to: Array(buttons.prefix(customImageCount)))
        }
        return columnStackView
    }

    /// 单选 / 多选开关行：文案 + Switch + 说明
    private func makeModeRowStackView() -> UIStackView {
        let rowStackView = UIStackView()
        rowStackView.axis = .horizontal
        rowStackView.alignment = .center
        rowStackView.spacing = 12

        let singleLabel = UILabel()
        singleLabel.text = "单选"
        singleLabel.font = .systemFont(ofSize: 15)
        singleLabel.textColor = .secondaryLabel

        modeSwitch.isOn = viewModel.isMultipleSelectionEnabled
        modeSwitch.addTarget(self, action: #selector(modeSwitchValueChanged), for: .valueChanged)

        let multiLabel = UILabel()
        multiLabel.text = "多选"
        multiLabel.font = .systemFont(ofSize: 15)
        multiLabel.textColor = .secondaryLabel

        modeCaptionLabel.font = .systemFont(ofSize: 13)
        modeCaptionLabel.textColor = .tertiaryLabel
        modeCaptionLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        rowStackView.addArrangedSubview(singleLabel)
        rowStackView.addArrangedSubview(modeSwitch)
        rowStackView.addArrangedSubview(multiLabel)
        rowStackView.addArrangedSubview(modeCaptionLabel)
        return rowStackView
    }

    /// 两列网格展示六种布局；按钮铺满单元格（背景即可点区域）
    private func makeLayoutGridStackView() -> UIStackView {
        let gridStackView = UIStackView()
        gridStackView.axis = .vertical
        gridStackView.spacing = 12
        gridStackView.alignment = .fill

        // 每两个按钮一行，奇数个时右侧补空白占位
        let rowStackViews = stride(from: 0, to: layoutRadioButtons.count, by: 2).map { start -> UIStackView in
            let rowStackView = UIStackView()
            rowStackView.axis = .horizontal
            rowStackView.spacing = 12
            rowStackView.distribution = .fillEqually
            rowStackView.alignment = .fill

            rowStackView.addArrangedSubview(layoutRadioButtons[start])
            if start + 1 < layoutRadioButtons.count {
                rowStackView.addArrangedSubview(layoutRadioButtons[start + 1])
            } else {
                rowStackView.addArrangedSubview(UIView())
            }
            return rowStackView
        }
        rowStackViews.forEach(gridStackView.addArrangedSubview)
        return gridStackView
    }

    // MARK: - 分组与样式

    /// 将各组 `linkGroup`，设置默认选中，并监听点击以刷新结果
    private func configureRadioGroups() {
        ZHHRadioButton.linkGroup(leftRadioButtons)
        leftRadioButtons.first?.isSelected = true

        ZHHRadioButton.linkGroup(rightRadioButtons)
        rightRadioButtons.first?.isSelected = true

        // 树形半选：子项各自独立多选，不进同一互斥组；初始勾选首项以展示半选
        treeChildButtons.first?.isSelected = true
        syncTreeParentFromChildren()

        ZHHRadioButton.linkGroup(layoutRadioButtons)
        layoutRadioButtons.first?.isSelected = true

        (leftRadioButtons + rightRadioButtons + layoutRadioButtons).forEach {
            $0.addTarget(self, action: #selector(radioButtonTouchUpInside), for: .touchUpInside)
        }
        treeParentButton.addTarget(self, action: #selector(treeParentTouchUpInside), for: .touchUpInside)
        treeChildButtons.forEach {
            $0.addTarget(self, action: #selector(treeChildTouchUpInside), for: .touchUpInside)
        }
    }

    /// 半选演示区：父节点 + 缩进子项
    private func makeTreeSectionStackView() -> UIStackView {
        let sectionStackView = UIStackView()
        sectionStackView.axis = .vertical
        sectionStackView.alignment = .leading
        sectionStackView.spacing = 10

        sectionStackView.addArrangedSubview(treeParentButton)

        let childrenStackView = UIStackView()
        childrenStackView.axis = .vertical
        childrenStackView.alignment = .leading
        childrenStackView.spacing = 12
        childrenStackView.isLayoutMarginsRelativeArrangement = true
        childrenStackView.layoutMargins = UIEdgeInsets(top: 0, left: 28, bottom: 0, right: 0)
        treeChildButtons.forEach(childrenStackView.addArrangedSubview)
        sectionStackView.addArrangedSubview(childrenStackView)
        return sectionStackView
    }

    /// 为指定按钮设置自定义未选中 / 选中图标
    /// - Parameter buttons: 需要替换 SF Symbol 的按钮
    private func applyCustomRadioImages(to buttons: [ZHHRadioButton]) {
        let normal = UIImage(named: "ic_radio_normal")
        let selected = UIImage(named: "ic_radio_selected")
        buttons.forEach {
            $0.iconImage = normal
            $0.iconImageSelected = selected
        }
    }

    /// 创建统一样式的 Radio 按钮
    /// - Parameters:
    ///   - title: 标题文案
    ///   - layout: 图文相对位置
    private func makeRadioButton(title: String, layout: ZHHRadioButtonContentLayout) -> ZHHRadioButton {
        let button = ZHHRadioButton(type: .custom)
        button.setTitle(title, for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleFont = .systemFont(ofSize: 15)
        button.iconSize = CGSize(width: 20, height: 20)
        button.iconColor = .systemBlue
        button.indicatorColor = .systemBlue
        button.marginWidth = 6
        button.contentLayout = layout

        switch layout {
        case .top, .bottom, .imageOnly:
            // 上下图文 / 仅图：内容居中，适合卡片格
            button.contentHorizontalAlignment = .center
        default:
            // 左右图文：左对齐并按内容撑开宽度
            button.contentHorizontalAlignment = .leading
            button.setContentHuggingPriority(.required, for: .horizontal)
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true
        }
        return button
    }

    /// 创建区块标题 Label
    /// - Parameter text: 标题文案
    private func sectionTitleLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }

    /// 统一结果 Label 的字体与颜色
    /// - Parameter label: 待配置的 Label
    private func configureResultLabel(_ label: UILabel) {
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
    }

    // MARK: - 交互

    /// 开关切换：左右两组同步单/多选，并刷新说明与结果
    @objc private func modeSwitchValueChanged() {
        viewModel.updateMultipleSelectionEnabled(modeSwitch.isOn)
        applySelectionMode(viewModel.isMultipleSelectionEnabled, to: leftRadioButtons)
        applySelectionMode(viewModel.isMultipleSelectionEnabled, to: rightRadioButtons)
        bindViewModel()
    }

    /// 切换单/多选；切回单选时若已选多项则只保留第一项
    /// - Parameters:
    ///   - isMultiple: 是否多选
    ///   - group: 目标按钮组
    private func applySelectionMode(_ isMultiple: Bool, to group: [ZHHRadioButton]) {
        guard let first = group.first else { return }
        // 组内会同步 isMultipleSelectionEnabled（及方框形态）
        first.isMultipleSelectionEnabled = isMultiple

        if !isMultiple {
            let selectedButtons = first.selectedButtons
            let selectedTitles = selectedButtons.compactMap { $0.title(for: .normal) }
            let keepTitle = viewModel.titleToKeepForSingleSelection(
                selectedTitles: selectedTitles,
                fallbackTitle: first.title(for: .normal)
            )
            selectedButtons.forEach { $0.isSelected = false }
            if let keepTitle,
               let keepButton = group.first(where: { $0.title(for: .normal) == keepTitle }) {
                keepButton.isSelected = true
            }
        }
    }

    /// 更新开关旁说明文案
    private func updateModeCaptionLabel() {
        modeCaptionLabel.text = viewModel.modeCaptionText
    }

    /// 任意 Radio 点击后刷新结果区
    @objc private func radioButtonTouchUpInside() {
        updateResultLabels()
    }

    /// 父节点点击：未全选则全选，已全选则全清；再回写父节点三态
    @objc private func treeParentTouchUpInside() {
        let selectAll = !treeChildButtons.allSatisfy(\.isSelected)
        treeChildButtons.forEach { $0.isSelected = selectAll }
        syncTreeParentFromChildren()
        updateResultLabels()
    }

    /// 子项点击：回写父节点三态
    @objc private func treeChildTouchUpInside() {
        syncTreeParentFromChildren()
        updateResultLabels()
    }

    /// 按子项选中情况刷新父节点：全选 / 半选 / 未选
    private func syncTreeParentFromChildren() {
        let selectedCount = treeChildButtons.filter(\.isSelected).count
        let total = treeChildButtons.count

        if selectedCount == 0 {
            treeParentButton.isIndeterminate = false
            treeParentButton.isSelected = false
        } else if selectedCount == total {
            treeParentButton.isIndeterminate = false
            treeParentButton.isSelected = true
        } else {
            treeParentButton.isSelected = false
            treeParentButton.isIndeterminate = true
        }
    }

    /// 更新选项组、半选树与布局组的结果文案
    private func updateResultLabels() {
        optionResultLabel.text = viewModel.optionResultText(
            leftSelectedTitles: selectedTitles(in: leftRadioButtons),
            rightSelectedTitles: selectedTitles(in: rightRadioButtons)
        )

        let parentState: String
        if treeParentButton.isIndeterminate {
            parentState = "半选"
        } else if treeParentButton.isSelected {
            parentState = "全选"
        } else {
            parentState = "未选"
        }
        treeResultLabel.text = viewModel.treeResultText(
            parentState: parentState,
            childSelectedTitles: treeChildButtons.filter(\.isSelected).compactMap { $0.title(for: .normal) }
        )

        layoutResultLabel.text = viewModel.layoutResultText(
            selectedTitle: layoutRadioButtons.first?.selectedButton?.title(for: .normal)
        )
    }

    /// 读取一组当前选中标题（多选取全部，单选取一项）
    /// - Parameter group: 按钮组
    private func selectedTitles(in group: [ZHHRadioButton]) -> [String] {
        guard let first = group.first else { return [] }
        if viewModel.isMultipleSelectionEnabled {
            return first.selectedButtons.compactMap { $0.title(for: .normal) }
        }
        if let title = first.selectedButton?.title(for: .normal) {
            return [title]
        }
        return []
    }
}

// MARK: - UIImage + Color

private extension UIImage {

    /// 用纯色生成图片，便于 `setBackgroundImage`（与业务侧 `UIImage(color:)` 写法一致）
    /// - Parameters:
    ///   - color: 填充色
    ///   - size: 图片尺寸，默认 1×1
    convenience init?(color: UIColor, size: CGSize = CGSize(width: 1, height: 1)) {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        guard let cgImage = image.cgImage else { return nil }
        self.init(cgImage: cgImage, scale: image.scale, orientation: .up)
    }
}
