#
# 发布前请执行: pod lib lint ZHHRadioButton.podspec
#

Pod::Spec.new do |s|
  s.name             = 'ZHHRadioButton'
  s.version          = '0.3.0'
  s.summary          = 'Swift 单选 / 多选 Radio Button，支持分组、半选与自定义图标，可供 OC 调用。'

  s.description      = <<-DESC
ZHHRadioButton 是可定制的 UIButton 子类：圆形/方形指示器、左右图标、
单选互斥组与可选多选（方框）；支持 indeterminate 半选与 touchAreaInsets 热区外扩；
Swift 实现，Objective-C 可用。
                       DESC

  s.homepage         = 'https://github.com/yue5yueliang/ZHHRadioButton'
  s.screenshots      = ['https://raw.githubusercontent.com/yue5yueliang/ZHHRadioButton/master/screenshots/example.png']
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { '桃色三岁' => '136769890@qq.com' }
  s.source           = { :git => 'https://github.com/yue5yueliang/ZHHRadioButton.git', :tag => s.version.to_s }

  s.ios.deployment_target = '15.0'
  s.swift_version         = '5.0'

  s.source_files = 'ZHHRadioButton/Classes/**/*'
  s.resource_bundles = { 'ZHHRadioButton' => ['ZHHRadioButton/PrivacyInfo.xcprivacy'] }
  s.frameworks   = 'UIKit', 'QuartzCore'
end
