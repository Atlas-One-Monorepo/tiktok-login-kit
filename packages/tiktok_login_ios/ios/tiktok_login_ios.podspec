Pod::Spec.new do |s|
  s.name             = 'tiktok_login_ios'
  s.version          = '1.0.0'
  s.summary          = 'iOS implementation of the tiktok_login Flutter plugin.'
  s.description      = 'Secure Flutter wrapper around the official TikTok Login Kit for iOS.'
  s.homepage         = 'https://github.com/lleo132/tiktok_login'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'Leonardo Campos' => 'lleo132' }
  s.source           = {
    :git => 'https://github.com/lleo132/tiktok_login.git',
    :tag => "tiktok_login_ios-v#{s.version}"
  }
  s.source_files     = 'tiktok_login_ios/Sources/tiktok_login_ios/**/*.{swift}'
  s.resource_bundles = {
    'tiktok_login_ios_privacy' => ['tiktok_login_ios/Sources/tiktok_login_ios/PrivacyInfo.xcprivacy']
  }
  s.dependency 'Flutter'
  s.dependency 'TikTokOpenAuthSDK', '2.5.0'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.9'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386'
  }
end
