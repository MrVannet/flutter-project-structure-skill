#!/usr/bin/env ruby
# For fresh validation fixtures only; never apply to existing customer projects.
require 'xcodeproj'
require 'fileutils'
require 'rexml/document'
require 'rexml/formatters/default'

root = File.expand_path(ARGV.fetch(0))
raise 'fixture package mismatch' unless File.read(File.join(root, 'pubspec.yaml')).include?("name: skill_validation\n")
path = File.join(root, 'ios', 'Runner.xcodeproj')
project = Xcodeproj::Project.open(path)
runner = project.targets.find { |target| target.name == 'Runner' }
raise 'missing Runner' unless runner
flavors = %w[sit uat preprod prod]
firebase_names = {'sit'=>'SIT', 'uat'=>'UAT', 'preprod'=>'PreProd', 'prod'=>'PROD'}
modes = %w[Debug Profile Release]
base_id = 'com.example.skillvalidation'
scheme_dir = File.join(path, 'xcshareddata', 'xcschemes')
source_scheme = File.join(scheme_dir, 'Runner.xcscheme')
raise 'missing generated shared scheme' unless File.file?(source_scheme)
raise 'unexpected existing flavors' if flavors.any? { |f| File.exist?(File.join(scheme_dir, "#{f}.xcscheme")) }

# Clone existing settings and base xcconfig references using xcodeproj.
# Project and all targets must share the same configuration names.
([project.root_object] + project.targets).each do |object|
  list = object.build_configuration_list
  original = list.build_configurations.to_a
  modes.each do |mode|
    source = original.find { |c| c.name == mode } || original.find { |c| c.name == 'Release' }
    raise "missing base #{mode}" unless source
    flavors.each do |flavor|
      name = "#{mode}-#{flavor}"
      raise "configuration exists: #{name}" if list.build_configurations.any? { |c| c.name == name }
      copy = project.new(Xcodeproj::Project::Object::XCBuildConfiguration)
      copy.name = name
      copy.build_settings = Marshal.load(Marshal.dump(source.build_settings))
      copy.base_configuration_reference = source.base_configuration_reference
      settings = copy.build_settings
      old = settings['IPHONEOS_DEPLOYMENT_TARGET'].to_s
      settings['IPHONEOS_DEPLOYMENT_TARGET'] = old.to_f >= 15.0 ? old : '15.0'
      if object == runner
        settings['PRODUCT_BUNDLE_IDENTIFIER'] = base_id + (flavor == 'prod' ? '' : ".#{flavor}")
        settings['APP_DISPLAY_NAME'] = "Skill Validation #{flavor.upcase}"
        settings['APP_ENVIRONMENT'] = flavor
        settings['INFOPLIST_FILE'] = "Runner/Info-#{flavor}.plist"
        settings['GENERATE_INFOPLIST_FILE'] = 'NO'
        settings['FIREBASE_PLIST_FILE'] = "Runner/Config/GoogleService-Info-#{firebase_names.fetch(flavor)}.plist"
        # Firebase disabled on fixture; do not add a Firebase resource or build phase.
        raise "missing Info plist for #{flavor}" unless File.file?(File.join(root, 'ios', settings['INFOPLIST_FILE']))
      elsif object.respond_to?(:name) && object.name == 'RunnerTests'
        settings['PRODUCT_BUNDLE_IDENTIFIER'] = base_id + ".#{flavor}.tests"
      end
      list.build_configurations << copy
    end
  end
  original.each do |config|
    old = config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'].to_s
    config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0' if old.to_f < 15.0
  end
end
project.save

# Duplicate Flutter's own shared scheme XML; target IDs and build actions remain intact.
flavors.each do |flavor|
  xml = REXML::Document.new(File.read(source_scheme))
  actions = {'LaunchAction'=>'Debug','TestAction'=>'Debug','AnalyzeAction'=>'Debug',
             'ProfileAction'=>'Profile','ArchiveAction'=>'Release'}
  actions.each do |action, mode|
    element = xml.root.elements[action]
    raise "missing scheme #{action}" unless element
    element.attributes['buildConfiguration'] = "#{mode}-#{flavor}"
  end
  File.open(File.join(scheme_dir, "#{flavor}.xcscheme"), 'w') { |f| REXML::Formatters::Default.new.write(xml, f) }
end

# The Python generator cloned the SDK's Info.plist into the four flavor files.
# Keep the original Info.plist untouched. Xcode selects via INFOPLIST_FILE.
# Do not add any plist (Info or Firebase) to Copy Bundle Resources here.

# If Flutter created a Podfile, extend its existing project mapping.
podfile = File.join(root, 'ios', 'Podfile')
if File.exist?(podfile)
  contents = File.read(podfile)
  pattern = /project\s+['"]Runner['"]\s*,\s*\{[^}]*\}/m
  raise 'Unrecognized generated Podfile project mapping' unless contents.match?(pattern)
  mapping = ["'Debug' => :debug", "'Profile' => :release", "'Release' => :release"]
  flavors.each do |flavor|
    modes.each { |mode| mapping << "'#{mode}-#{flavor}' => :#{mode == 'Debug' ? 'debug' : 'release'}" }
  end
  contents = contents.sub(pattern, "project 'Runner', {\n  #{mapping.join(",\n  ")}\n}")
  contents = contents.sub(/^\s*#?\s*platform\s+:ios\s*,\s*['"][^'"]+['"]/, "platform :ios, '15.0'")
  File.write(podfile, contents)
else
  puts 'No Podfile generated; retaining Flutter SPM setup. If Flutter generates a Podfile later, inspect its mapping.'
end
puts 'Configured four shared schemes and twelve configurations in the new validation fixture.'
