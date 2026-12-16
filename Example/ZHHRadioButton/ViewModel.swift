//
//  ViewModel.swift
//  ZHHRadioButton
//
//  Created by 桃色三岁 on 04/20/2025.
//  Copyright (c) 2025 桃色三岁. All rights reserved.
//

import Foundation
import ZHHRadioButton

/// 内容布局演示项
struct LayoutItem {
    let title: String
    let layout: ZHHRadioButtonContentLayout
}

/// Demo 页 ViewModel：持有展示数据、选择模式，并产出结果文案
final class ViewModel {

    // MARK: - 展示文案

    let navigationTitle = "ZHHRadioButton"
    let optionsSectionTitle = "选项（左右两组 · 开关同时控制单/多选）"
    let treeSectionTitle = "半选 / 热区（父节点三态 · 默认外扩约 8pt）"
    let layoutSectionTitle = "内容布局（图上文下 / 左右 / 下上 / 仅图 / 仅文）"
    let leftColumnTitle = "水果"
    let rightColumnTitle = "语言"
    let treeParentTitle = "全选"
    let treeChildTitles = ["子项 A", "子项 B", "子项 C"]

    // MARK: - 选项数据

    /// 左侧「水果」选项标题
    let leftTitles = ["苹果", "香蕉", "橙子", "葡萄", "西瓜"]
    /// 右侧「语言」选项标题
    let rightTitles = ["Swift", "Objective-C", "Kotlin", "Java", "Rust"]
    /// 左侧前 N 个使用自定义图标
    let leftCustomImageCount = 2

    /// 内容布局演示项（六种 contentLayout）
    let layoutItems: [LayoutItem] = [
        LayoutItem(title: "上图", layout: .top),
        LayoutItem(title: "左图", layout: .leading),
        LayoutItem(title: "右图", layout: .trailing),
        LayoutItem(title: "下图", layout: .bottom),
        LayoutItem(title: "仅图", layout: .imageOnly),
        LayoutItem(title: "仅文", layout: .textOnly)
    ]

    // MARK: - 状态

    /// 是否多选（同时作用于左右两组）
    private(set) var isMultipleSelectionEnabled = false

    /// 开关旁说明文案
    var modeCaptionText: String {
        isMultipleSelectionEnabled ? "可同时勾选多项" : "组内互斥只选一项"
    }

    // MARK: - 意图

    /// 更新单/多选模式
    /// - Parameter isEnabled: 是否开启多选
    func updateMultipleSelectionEnabled(_ isEnabled: Bool) {
        isMultipleSelectionEnabled = isEnabled
    }

    /// 切回单选时，决定保留的标题；无选中则回退到默认项
    /// - Parameters:
    ///   - selectedTitles: 当前已选标题
    ///   - fallbackTitle: 无选中时的默认标题
    func titleToKeepForSingleSelection(selectedTitles: [String], fallbackTitle: String?) -> String? {
        if let first = selectedTitles.first {
            return first
        }
        return fallbackTitle
    }

    /// 左右选项组结果文案
    /// - Parameters:
    ///   - leftSelectedTitles: 水果组已选标题
    ///   - rightSelectedTitles: 语言组已选标题
    func optionResultText(leftSelectedTitles: [String], rightSelectedTitles: [String]) -> String {
        let left = displayText(for: leftSelectedTitles)
        let right = displayText(for: rightSelectedTitles)
        return "\(leftColumnTitle)：\(left)\n\(rightColumnTitle)：\(right)"
    }

    /// 内容布局组结果文案
    /// - Parameter selectedTitle: 当前选中标题
    func layoutResultText(selectedTitle: String?) -> String {
        "当前选中：\(selectedTitle ?? "无")"
    }

    /// 树形半选结果文案
    /// - Parameters:
    ///   - parentState: 父节点展示态（未选 / 半选 / 全选）
    ///   - childSelectedTitles: 已选子项标题
    func treeResultText(parentState: String, childSelectedTitles: [String]) -> String {
        let children = childSelectedTitles.isEmpty ? "无" : childSelectedTitles.joined(separator: "、")
        return "父节点：\(parentState)\n子项：\(children)"
    }

    /// 按当前单/多选模式生成一组的展示文案
    /// - Parameter selectedTitles: 已选标题列表
    func displayText(for selectedTitles: [String]) -> String {
        if isMultipleSelectionEnabled {
            return selectedTitles.isEmpty ? "无" : selectedTitles.joined(separator: "、")
        }
        return selectedTitles.first ?? "无"
    }
}
