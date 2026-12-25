# Merge in existing CocoaPods Podfile only. Do not generate for SPM projects.
project 'Runner', {
  'Debug' => :debug, 'Profile' => :release, 'Release' => :release,
  'Debug-sit' => :debug, 'Profile-sit' => :release, 'Release-sit' => :release,
  'Debug-uat' => :debug, 'Profile-uat' => :release, 'Release-uat' => :release,
  'Debug-preprod' => :debug, 'Profile-preprod' => :release, 'Release-preprod' => :release,
  'Debug-prod' => :debug, 'Profile-prod' => :release, 'Release-prod' => :release
}
