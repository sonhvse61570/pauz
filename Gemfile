source "https://rubygems.org"

gem "fastlane"

# Fastlane is invoked from android/ and ios/; load the Android plugin set
# from the android fastlane directory rather than the default ./fastlane.
plugins_path = File.join(File.dirname(__FILE__), "android", "fastlane", "Pluginfile")
eval_gemfile(plugins_path) if File.exist?(plugins_path)
