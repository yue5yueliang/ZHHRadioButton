//
//  ZHHRadioButton+Group.swift
//  ZHHRadioButton
//
//  Created by 桃色三岁 on 04/20/2025.
//  Copyright (c) 2025 桃色三岁. All rights reserved.
//

import UIKit

public extension ZHHRadioButton {

    /// 其他属于同一组的单选按钮（经共享 Group 聚合，弱引用成员）。
    /// 重设时会先退出旧组再加入新组。
    @objc var otherButtons: [ZHHRadioButton] {
        get {
            radioGroup?.members.filter { $0 !== self } ?? []
        }
        set {
            let members = [self] + newValue.filter { $0 !== self }
            ZHHRadioButtonGroup.link(members)
        }
    }

    /// 当前组中被选中的按钮（仅单选模式有效；多选时返回 `nil`）
    @objc var selectedButton: ZHHRadioButton? {
        guard !isMultipleSelectionEnabled else { return nil }
        if isSelected { return self }
        return otherButtons.first(where: \.isSelected)
    }

    /// 当前组中所有被选中的按钮（单选 / 多选均可用）
    @objc var selectedButtons: [ZHHRadioButton] {
        var result: [ZHHRadioButton] = []
        if isSelected { result.append(self) }
        result.append(contentsOf: otherButtons.filter(\.isSelected))
        return result
    }

    /// 取消当前组中其他按钮的选中状态（用于单选互斥）
    @objc func deselectOtherButtons() {
        otherButtons.forEach { $0.isSelected = false }
    }

    /// 退出当前分组；其他成员之间的互链保持不变
    @objc func leaveGroup() {
        radioGroup?.remove(self)
    }

    /// 将多个按钮编成同一组（会先让各按钮退出各自旧组）
    /// - Parameter buttons: 需要互链的按钮数组
    @objc class func linkGroup(_ buttons: [ZHHRadioButton]) {
        ZHHRadioButtonGroup.link(buttons)
    }
}
