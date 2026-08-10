require "shellwords"

defaults tailwind_cli_url: "https://github.com/dobicinaitis/tailwind-cli-extra/releases/download/v2.9.4/tailwindcss-extra-linux-x64",
         tailwind_cli_sha256: "18ee5321b26f37ba9d04e49580c163241ec1b9cc24716c6c855338d82df03f7d"

def install_tailwind
  target = paths.shared.join("bin/tailwindcss")
  download = paths.shared.join("bin/tailwindcss.download")
  return if !dry_run? && remote.run?("sh", "-c", valid_tailwind_command(target), silent: true)

  remote.mkdir_p target.dirname
  remote.run "curl", "-fsSL", "-o", download, settings.fetch(:tailwind_cli_url)
  remote.run "sh", "-c", checksum_command(download)
  remote.run "chmod", "+x", download
  remote.run "mv", "-f", download, target
end

private

def valid_tailwind_command(path)
  "test -x #{path.to_s.shellescape} && #{checksum_command(path)}"
end

def checksum_command(path)
  checksum = settings.fetch(:tailwind_cli_sha256).to_s.shellescape
  filename = path.to_s.shellescape
  "printf '%s  %s\\n' #{checksum} #{filename} | sha256sum --check --status"
end
