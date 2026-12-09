class WireguardAutovpnMacos < Formula
  desc "Zero-polling, event-driven WireGuard split-tunnel automation for macOS"
  homepage "https://github.com/rajivghandi767/wireguard-autovpn-macos"
  url "https://github.com/rajivghandi767/wireguard-autovpn-macos/archive/refs/tags/v1.1.1.tar.gz"
  sha256 "e582a34ef0b722fb91856ba7a81f9abf9b9ec7205610f468dd75da163dc3fa78"
  license "MIT"
  head "https://github.com/rajivghandi767/wireguard-autovpn-macos.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "bash"
  depends_on :macos
  depends_on "wireguard-tools"

  def install
    bin.install "bin/wireguard-auto"
    pkgshare.install "config/autovpn.conf.example"
    pkgshare.install "config/com.wireguard.autovpn.plist"
  end

  def caveats
    <<~EOS
      1. Install and start the root-protected LaunchDaemon (also creates/preserves autovpn.conf):
           sudo #{opt_bin}/wireguard-auto install-daemon

      2. Edit your trusted home Wi-Fi SSIDs and/or Gateway MACs in:
           #{etc}/wireguard/autovpn.conf

      3. Verify your network status and Gateway MAC:
           wireguard-auto status

      4. After running `brew upgrade wireguard-autovpn-macos`, refresh the root daemon binary:
           sudo #{opt_bin}/wireguard-auto install-daemon

      5. Before running `brew uninstall wireguard-autovpn-macos`, unload and remove the daemon:
           sudo #{opt_bin}/wireguard-auto uninstall-daemon
    EOS
  end

  test do
    assert_match "wireguard-auto v#{version}", shell_output("#{bin}/wireguard-auto --version")
    assert_match "Usage: wireguard-auto", shell_output("#{bin}/wireguard-auto --help")

    assert_path_exists pkgshare/"autovpn.conf.example"
    assert_path_exists pkgshare/"com.wireguard.autovpn.plist"
    system "/usr/bin/plutil", "-lint", pkgshare/"com.wireguard.autovpn.plist"

    wg_dir = testpath/"etc/wireguard"
    run_dir = testpath/"run"
    wg_dir.mkpath
    run_dir.mkpath
    config_file = wg_dir/"autovpn.conf"
    config_file.write <<~EOS
      WG_INTERFACE="testvpn"
      TRUSTED_SSIDS=("TestHomeWiFi")
    EOS

    ENV["WG_DIR"] = wg_dir
    ENV["CONFIG_FILE"] = config_file
    ENV["RUN_DIR"] = run_dir
    ENV["WG_RUN_DIR"] = run_dir/"wireguard"
    ENV["LOG_FILE"] = testpath/"wireguard-auto.log"
    ENV["SKIP_ROOT_OWNERSHIP_CHECK"] = "1"

    status_output = shell_output("#{bin}/wireguard-auto status")
    assert_match "Split Profile       : testvpn", status_output
    assert_match "Auto-Connect Mode   : ENABLED (automatic)", status_output
  end
end
