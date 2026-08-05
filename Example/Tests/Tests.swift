import XCTest
import UIKit
import ZHHRadioButton

final class Tests: XCTestCase {

    private var retainedWindows: [UIWindow] = []

    override func tearDown() {
        retainedWindows.removeAll()
        super.tearDown()
    }

    private func makeButton(_ title: String) -> ZHHRadioButton {
        let button = ZHHRadioButton(frame: .zero)
        button.animationDuration = 0
        button.setTitle(title, for: .normal)
        button.indicatorColor = .systemBlue
        button.iconColor = .systemBlue
        button.frame = CGRect(x: 0, y: 0, width: 120, height: 44)
        button.updateConfiguration()
        return button
    }

    /// 挂到真实 UIWindow，便于稳定回读 `configuration`
    @discardableResult
    private func hostInWindow(_ button: ZHHRadioButton) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 568))
        let host = UIViewController()
        host.view.backgroundColor = .systemBackground
        button.translatesAutoresizingMaskIntoConstraints = true
        button.frame = CGRect(x: 20, y: 80, width: 160, height: 48)
        host.view.addSubview(button)
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        button.updateConfiguration()
        retainedWindows.append(window)
        return window
    }

    func testLinkGroupMutualExclusion() {
        let a = makeButton("A")
        let b = makeButton("B")
        let c = makeButton("C")
        ZHHRadioButton.linkGroup([a, b, c])

        a.isSelected = true
        XCTAssertTrue(a.isSelected)
        XCTAssertFalse(b.isSelected)
        XCTAssertFalse(c.isSelected)
        XCTAssertEqual(a.selectedButton?.title(for: .normal), "A")

        b.isSelected = true
        XCTAssertFalse(a.isSelected)
        XCTAssertTrue(b.isSelected)
        XCTAssertEqual(b.selectedButton?.title(for: .normal), "B")
    }

    func testRelinkLeavesOldGroup() {
        let a = makeButton("A")
        let b = makeButton("B")
        let c = makeButton("C")
        ZHHRadioButton.linkGroup([a, b])
        a.isSelected = true

        ZHHRadioButton.linkGroup([b, c])
        c.isSelected = true

        XCTAssertTrue(a.isSelected, "A 已不在新组，选中态应保留")
        XCTAssertFalse(b.isSelected)
        XCTAssertTrue(c.isSelected)
        XCTAssertTrue(a.otherButtons.isEmpty)
        XCTAssertEqual(b.otherButtons.count, 1)
        XCTAssertTrue(b.otherButtons.contains(where: { $0 === c }))
    }

    func testMultipleSelectionToggleAndSquareRestore() {
        let a = makeButton("A")
        let b = makeButton("B")
        ZHHRadioButton.linkGroup([a, b])
        XCTAssertFalse(a.isIconSquare)

        a.isMultipleSelectionEnabled = true
        XCTAssertTrue(a.isMultipleSelectionEnabled)
        XCTAssertTrue(b.isMultipleSelectionEnabled)
        XCTAssertTrue(a.isIconSquare)
        XCTAssertTrue(b.isIconSquare)

        a.isSelected = true
        b.isSelected = true
        XCTAssertEqual(a.selectedButtons.count, 2)

        a.isSelected = false
        XCTAssertEqual(a.selectedButtons.count, 1)

        a.isMultipleSelectionEnabled = false
        XCTAssertFalse(a.isIconSquare)
        XCTAssertFalse(b.isIconSquare)
    }

    func testLargeGroupBroadcastIsShared() {
        let buttons = (0..<40).map { makeButton("Item\($0)") }
        ZHHRadioButton.linkGroup(buttons)

        XCTAssertEqual(buttons[0].otherButtons.count, 39)
        XCTAssertEqual(buttons[20].otherButtons.count, 39)

        buttons[0].isMultipleSelectionEnabled = true
        XCTAssertTrue(buttons.allSatisfy(\.isMultipleSelectionEnabled))
        XCTAssertTrue(buttons.allSatisfy(\.isIconSquare))

        buttons[0].animationDuration = 0.15
        XCTAssertTrue(buttons.allSatisfy { abs($0.animationDuration - 0.15) < 0.0001 })

        buttons[7].isSelected = true
        XCTAssertEqual(buttons.filter(\.isSelected).count, 1)
        XCTAssertTrue(buttons[7].isSelected)
    }

    func testContentLayoutVisibility() {
        XCTAssertTrue(ZHHRadioButtonContentLayout.leading.showsImage)
        XCTAssertTrue(ZHHRadioButtonContentLayout.leading.showsTitle)
        XCTAssertTrue(ZHHRadioButtonContentLayout.imageOnly.showsImage)
        XCTAssertFalse(ZHHRadioButtonContentLayout.imageOnly.showsTitle)
        XCTAssertFalse(ZHHRadioButtonContentLayout.textOnly.showsImage)
        XCTAssertTrue(ZHHRadioButtonContentLayout.textOnly.showsTitle)
    }

    func testImageOnlyKeepsReadableTitle() {
        let button = makeButton("仅图")
        button.contentLayout = .imageOnly
        button.isSelected = true

        XCTAssertEqual(button.title(for: .normal), "仅图")
        XCTAssertFalse(button.contentLayout.showsTitle)
        XCTAssertTrue(button.contentLayout.showsImage)
        XCTAssertEqual(button.accessibilityLabel, "仅图")
    }

    func testSelectedTitleFollowsIndicatorByDefault() {
        let button = makeButton("标题")
        button.setTitleColor(.label, for: .normal)
        button.indicatorColor = .systemRed
        XCTAssertTrue(button.selectedTitleFollowsIndicator)
        button.isSelected = true
        XCTAssertTrue(button.isSelected)
    }

    func testExplicitSelectedTitleColorDisablesFollow() {
        let button = makeButton("标题")
        button.setTitleColor(.label, for: .normal)
        button.setTitleColor(.systemGreen, for: .selected)
        button.indicatorColor = .systemRed
        XCTAssertFalse(button.selectedTitleFollowsIndicator)
        button.isSelected = true
        XCTAssertTrue(button.isSelected)
    }

    func testLeaveGroup() {
        let a = makeButton("A")
        let b = makeButton("B")
        ZHHRadioButton.linkGroup([a, b])
        a.leaveGroup()
        XCTAssertTrue(a.otherButtons.isEmpty)
        XCTAssertTrue(b.otherButtons.isEmpty)
    }

    func testAccessibilityLabel() {
        let button = makeButton("选项")
        button.isSelected = true
        XCTAssertEqual(button.accessibilityLabel, "选项")
        button.isSelected = false
        XCTAssertEqual(button.accessibilityLabel, "选项")
    }

    func testSetImageDoesNotOverrideIconImage() {
        let button = makeButton("图")
        let custom = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { _ in }
        button.iconImage = custom
        button.setImage(UIImage(), for: .normal)
        XCTAssertTrue(button.iconImage === custom)
    }

    func testConfigurationTitleAndImageInWindow() {
        let button = makeButton("窗内")
        hostInWindow(button)

        XCTAssertEqual(button.configuration?.title, "窗内")
        XCTAssertNotNil(button.configuration?.image)
        XCTAssertEqual(button.configuration?.imagePlacement, NSDirectionalRectEdge.leading)
    }

    func testConfigurationImageOnlyInWindow() {
        let button = makeButton("仅图")
        button.contentLayout = .imageOnly
        hostInWindow(button)

        XCTAssertNil(button.configuration?.title)
        XCTAssertNil(button.configuration?.attributedTitle)
        XCTAssertNotNil(button.configuration?.image)
        XCTAssertEqual(button.title(for: .normal), "仅图")
    }

    func testConfigurationTextOnlyInWindow() {
        let button = makeButton("仅文")
        button.contentLayout = .textOnly
        hostInWindow(button)

        XCTAssertEqual(button.configuration?.title, "仅文")
        XCTAssertNil(button.configuration?.image)
    }

    func testConfigurationTopPlacementInWindow() {
        let button = makeButton("上图")
        button.contentLayout = .top
        hostInWindow(button)

        XCTAssertEqual(button.configuration?.imagePlacement, NSDirectionalRectEdge.top)
        XCTAssertEqual(button.configuration?.titleAlignment, .center)
    }
}
