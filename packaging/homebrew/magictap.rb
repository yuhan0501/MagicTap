cask "magictap" do
  version "1.0.0"
  sha256 "76694e80f84720bd3db0162718485015e74ddf5de2e98241bd1d6f1c38ffefc9"

  url "https://github.com/yuhan0501/MagicTap/releases/download/v#{version}/MagicTap-#{version}-universal.dmg"
  name "MagicTap"
  desc "Zone tap-to-click, palm rejection, and gesture customization for Magic Mouse"
  homepage "https://magictap.himenu.vip"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :ventura

  app "MagicTap.app"

  zap trash: [
    "~/Library/Application Support/MagicTap",
    "~/Library/Logs/magictap-events.log",
    "~/Library/Logs/magictap.log",
    "~/Library/Preferences/vip.himenu.magictap.plist",
  ]
end
