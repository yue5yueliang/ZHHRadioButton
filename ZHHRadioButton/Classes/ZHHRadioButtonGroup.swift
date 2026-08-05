//
//  ZHHRadioButtonGroup.swift
//  ZHHRadioButton
//
//  Created by 桃色三岁 on 04/20/2025.
//  Copyright (c) 2025 桃色三岁. All rights reserved.
//

import Foundation

/// 单选 / 多选互斥组。
/// 成员共享同一 `Group` 实例（按钮强引用 Group，Group 弱引用按钮），
/// 避免每人各持一份 O(n) 弱引用列表，组属性同步为单次遍历广播。
final class ZHHRadioButtonGroup {

    /// 弱引用盒子，避免 Group 与按钮互相强持有
    private final class WeakBox {
        weak var value: ZHHRadioButton?

        /// 用按钮实例创建弱引用包装
        init(_ value: ZHHRadioButton) { self.value = value }
    }

    /// 组内成员弱引用列表
    private var boxes: [WeakBox] = []

    /// 当前仍存活的成员（读取时会先剔除已释放引用）
    var members: [ZHHRadioButton] {
        prune()
        return boxes.compactMap(\.value)
    }

    /// 将按钮编入同一组；会先让各按钮退出旧组。复杂度 O(n)。
    /// - Parameter buttons: 需要互链的按钮数组（会去重并保持顺序）
    static func link(_ buttons: [ZHHRadioButton]) {
        let unique = Self.uniqueKeepingOrder(buttons)
        guard !unique.isEmpty else { return }

        // 先脱离各自旧组，避免残留交叉引用
        for button in unique {
            button.radioGroup?.remove(button)
        }

        // 新建共享组，成员统一挂上
        let group = ZHHRadioButtonGroup()
        group.boxes = unique.map { WeakBox($0) }
        for button in unique {
            button.radioGroup = group
        }
    }

    /// 从组中移除指定按钮；组空后由 ARC 回收 Group。
    /// - Parameter button: 要退出分组的按钮
    func remove(_ button: ZHHRadioButton) {
        // 剔除目标及已释放的弱引用
        boxes.removeAll { $0.value === button || $0.value == nil }
        if button.radioGroup === self {
            button.radioGroup = nil
        }
    }

    /// 向组内其他成员单向广播属性（不回写发起者，避免 O(n²) 互写）
    /// - Parameters:
    ///   - keyPath: 要同步的属性
    ///   - value: 新值
    ///   - source: 发起广播的按钮（会被跳过）
    func broadcast<T>(
        _ keyPath: ReferenceWritableKeyPath<ZHHRadioButton, T>,
        value: T,
        from source: ZHHRadioButton
    ) {
        for member in members where member !== source {
            // groupModifying 防止成员 didSet 再次向外广播
            member.groupModifying = true
            member[keyPath: keyPath] = value
            member.groupModifying = false
        }
    }

    /// 清理已释放的弱引用，保持 `boxes` 精简
    private func prune() {
        boxes.removeAll { $0.value == nil }
    }

    /// 按首次出现顺序去重，避免同一按钮重复入组
    /// - Parameter buttons: 原始按钮数组
    /// - Returns: 去重后的按钮数组
    private static func uniqueKeepingOrder(_ buttons: [ZHHRadioButton]) -> [ZHHRadioButton] {
        var result: [ZHHRadioButton] = []
        for button in buttons where !result.contains(where: { $0 === button }) {
            result.append(button)
        }
        return result
    }
}
