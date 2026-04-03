ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)
# Suppress libvips optional module warnings on Windows development setups.
# We use MiniMagick for Active Storage variants in development/test, so these
# missing optional codecs should not pollute every Rails boot.
ENV["VIPS_WARNING"] ||= "1"

require "bundler/setup" # Set up gems listed in the Gemfile.
require "bootsnap/setup" # Speed up boot time by caching expensive operations.
