import * as os from "os";
import * as path from "path";

export type Platform = "macos-x64" | "macos-arm64" | "linux-x64" | "linux-arm64" | "windows-x64";

export function getPlatform(): Platform {
  const platform = os.platform();
  const arch = os.arch();

  if (platform === "darwin") {
    if (arch === "x64") return "macos-x64";
    if (arch === "arm64") return "macos-arm64";
  } else if (platform === "linux") {
    if (arch === "x64") return "linux-x64";
    if (arch === "arm64") return "linux-arm64";
  } else if (platform === "win32") {
    if (arch === "x64") return "windows-x64";
  }

  throw new Error(`Unsupported platform: ${platform} ${arch}`);
}

export function getBinaryName(platform: Platform): string {
  return platform === "windows-x64" ? "mcp_server.exe" : "mcp_server";
}

export function getBinaryPath(extensionPath: string, platform: Platform): string {
  const binaryName = getBinaryName(platform);
  return path.join(extensionPath, "bin", platform, binaryName);
}

export function isWindowsPlatform(): boolean {
  return os.platform() === "win32";
}
