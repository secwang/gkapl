class Gkapl < Formula
  desc "APL interpreter built on top of the gk K interpreter"
  homepage "https://github.com/secwang/gkapl"
  url "https://github.com/secwang/gkapl.git", branch: "main"
  version "1.0.0"
  license "MIT"

  head "https://github.com/secwang/gkapl.git", branch: "main"

  uses_from_macos "curl"

  resource "gk" do
    url "https://github.com/cmh25/gk/archive/v5.6.0.tar.gz"
    sha256 "298f71ee3fef44f37f48a7a39d960970e2dcb44ed140a08dbaa321fc979a6aeb"
  end

  def install
    runtime = libexec/"gkapl"

    resource("gk").stage do
      system "make"
      runtime.install "gk"
    end

    runtime.install "gkapl.k", "load.k", "VERSION", "GK_VERSION", "GK_SHA256"
    runtime.install "std"
    runtime.install "lib"
    (runtime/"contrib").install "contrib/skills"
    bin.install "bin/gkapl"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gkapl --version")
    assert_equal "2", pipe_output("#{bin}/gkapl", "1+1\n").strip
  end
end
