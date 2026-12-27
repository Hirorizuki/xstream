#!/usr/bin/env bash
# Membuat proyek Xcode yang belum ada di repo, lalu menambalnya (khusus macOS).
set -euo pipefail

if [ -d ios/Runner.xcodeproj ]; then
  echo "Proyek iOS sudah ada, dilewati."
  exit 0
fi

flutter create --platforms=ios --org com.xstream --project-name xstream .
rm -f test/widget_test.dart

PBX=ios/Runner.xcodeproj/project.pbxproj
sed -i '' 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]*;/IPHONEOS_DEPLOYMENT_TARGET = 15.0;/g' "$PBX"
sed -i '' 's/com\.xstream\.xstream/com.xstream.app/g' "$PBX"

# URL scheme untuk Google Sign-In
SCHEME=$(/usr/libexec/PlistBuddy -c 'Print :REVERSED_CLIENT_ID' ios/Runner/GoogleService-Info.plist)
PLIST=ios/Runner/Info.plist
/usr/libexec/PlistBuddy \
  -c 'Add :CFBundleURLTypes array' \
  -c 'Add :CFBundleURLTypes:0 dict' \
  -c 'Add :CFBundleURLTypes:0:CFBundleURLSchemes array' \
  -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string $SCHEME" \
  "$PLIST"

# Daftarkan GoogleService-Info.plist ke target Runner agar ikut ke dalam app
ruby -e '
  require "xcodeproj"
  project = Xcodeproj::Project.open("ios/Runner.xcodeproj")
  target = project.targets.find { |t| t.name == "Runner" }
  ref = project.main_group["Runner"].new_file("GoogleService-Info.plist")
  target.add_resources([ref])
  project.save
'
