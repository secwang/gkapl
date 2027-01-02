class Gkapl < Formula
  desc "APL interpreter built on top of the gk K interpreter"
  homepage "https://github.com/secwang/gkapl"
  url "https://github.com/secwang/gkapl.git", branch: "main"
  version "1.0.0"
  license "MIT"

  head "https://github.com/secwang/gkapl.git", branch: "main"

  uses_from_macos "curl"

  pin_dir = File.expand_path("..", __dir__)
  gk_version = File.read(File.join(pin_dir, "GK_VERSION")).strip
  gk_sha256 = File.readlines(File.join(pin_dir, "GK_SHA256"))
                  .to_h(&:split)
                  .fetch(gk_version)

  resource "gk" do
    url "https://github.com/cmh25/gk/archive/#{gk_version}.tar.gz"
    sha256 gk_sha256
  end

  def install
    runtime = libexec/"gkapl"
    resource("gk").stage do
      system "make"
      (runtime/"bin").install "gk"
    end

    runtime.install "gkapl.k", "load.k", "GK_VERSION", "GK_SHA256"
    commit = Utils.popen_read("git", "-C", buildpath.to_s, "rev-parse", "--short", "HEAD").strip
    (runtime/"COMMIT").write(commit.empty? ? "unknown" : commit)
    runtime.install "std"
    runtime.install "lib"
    (runtime/"contrib").install "contrib/skills"
    bin.install "bin/gkapl"
  end

  test do
    assert_match(/\Agkapl ([0-9a-f]+|unknown)\n/, shell_output("#{bin}/gkapl --version"))
    assert_equal "2", pipe_output("#{bin}/gkapl", "1+1\n").strip
  end
end
