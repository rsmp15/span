require 'xcodeproj'
file = Dir.glob('*.xcodeproj').reject { |x| x.start_with?('Pods') }.first
raise 'No Expo application Xcode project' unless file
p = Xcodeproj::Project.open(file)
app = p.targets.find { |x| x.product_type == 'com.apple.product-type.application' }
raise 'No main application target' unless app
target = p.new_target(:ui_test_bundle, 'MotionReferenceUITests', :ios, '16.0')
target.product_name = 'MotionReferenceUITests'
target.product_reference.path = 'MotionReferenceUITests.xctest'
target.add_dependency(app)
source = p.main_group.new_file('MotionReferenceUITests.swift')
target.source_build_phase.add_file_reference(source)
target.build_configurations.each do |config|
  config.build_settings['PRODUCT_NAME'] = 'MotionReferenceUITests'
  config.build_settings['PRODUCT_MODULE_NAME'] = 'MotionReferenceUITests'
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'dev.span.motionref.uitests'
  config.build_settings['TEST_TARGET_NAME'] = app.name
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
  config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
  config.build_settings['TARGETED_DEVICE_FAMILY'] = '1'
end
p.save
schemefile = Dir.glob(File.join(file,'xcshareddata','xcschemes',"#{app.name}.xcscheme")).first
if schemefile
  scheme = Xcodeproj::XCScheme.new(schemefile)
  scheme.add_test_target(target)
  scheme.save!
else
  scheme = Xcodeproj::XCScheme.new
  scheme.configure_with_targets(app,target)
  scheme.save_as(p.path,app.name,true)
end
puts app.name
