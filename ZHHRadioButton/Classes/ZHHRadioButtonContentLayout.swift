//
//  ZHHRadioButtonContentLayout.swift
//  ZHHRadioButton
//
//  Created by 桃色三岁 on 04/20/2025.
//  Copyright (c) 2025 桃色三岁. All rights reserved.
//

import UIKit

/// 图文内容布局（基于 `UIButton.Configuration`）
@objc public enum ZHHRadioButtonContentLayout: Int {
    /// 图左文右（默认）
    case leading = 0
    /// 图右文左
    case trailing
    /// 图上文下
    case top
    /// 图下文上
    case bottom
    /// 只有图
    case imageOnly
    /// 只有文字
    case textOnly

    /// 映射到 `UIButton.Configuration.imagePlacement`
    public var configurationEdge: NSDirectionalRectEdge {
        switch self {
        case .top: return .top
        case .bottom: return .bottom
        case .leading, .imageOnly, .textOnly: return .leading
        case .trailing: return .trailing
        }
    }

    /// 上下排布标题居中，左右排布标题靠前
    public var titleAlignment: UIButton.Configuration.TitleAlignment {
        switch self {
        case .top, .bottom, .imageOnly: return .center
        case .leading, .trailing, .textOnly: return .leading
        }
    }

    /// 当前布局是否需要显示图标
    public var showsImage: Bool { self != .textOnly }

    /// 当前布局是否需要显示标题
    public var showsTitle: Bool { self != .imageOnly }
}
