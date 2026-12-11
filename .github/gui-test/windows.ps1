# GUI smoke test of the Windows installer: installs Mozart silently with
# Installer, starts the Oz Programming Interface (oz.exe, which starts the
# Emacs in EmacsDir), types
# C-. C-b in a buffer that holds {Browse lol}, and waits for the Browser.
# The GitHub Windows runners have a logged-in desktop, so windows really
# open, and key presses go through the Windows input queue.
# Screenshots and Emacs reports go to $env:GUI_TEST_OUT.
param(
  [Parameter(Mandatory)] [string] $Installer,
  [Parameter(Mandatory)] [string] $EmacsDir
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$out = $env:GUI_TEST_OUT
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class Win {
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);

  public static Dictionary<IntPtr, string> Visible() {
    var r = new Dictionary<IntPtr, string>();
    EnumWindows((h, l) => {
      if (IsWindowVisible(h)) {
        var sb = new StringBuilder(512);
        if (GetWindowText(h, sb, 512) > 0) r[h] = sb.ToString();
      }
      return true;
    }, IntPtr.Zero);
    return r;
  }

  public static void Key(byte vk, bool up) {
    keybd_event(vk, 0, up ? 2u : 0u, UIntPtr.Zero);
  }

  public static bool Focus(IntPtr h) {
    if (GetForegroundWindow() != h) {
      // Windows only lets the process that got the last input event take
      // the foreground: a lone Alt press and release makes that us.
      Key(0x12, false); Key(0x12, true);
      ShowWindow(h, 9);
      SetForegroundWindow(h);
    }
    return GetForegroundWindow() == h;
  }
}
'@

function Shot($name) {
  try {
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
    $bmp.Save((Join-Path $out "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
  } catch { Write-Host "screenshot $name failed: $_" }
}

$emacsclient = Join-Path $EmacsDir 'bin\emacsclient.exe'
function Ec([string] $expr) {
  # With a hard timeout: a busy or blocked Emacs must not hang the test.
  $psi = [System.Diagnostics.ProcessStartInfo]::new($emacsclient)
  foreach ($a in @('-f', $env:GUI_TEST_SERVER, '--eval', $expr)) { $psi.ArgumentList.Add($a) }
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $p = [System.Diagnostics.Process]::Start($psi)
  $stdout = $p.StandardOutput.ReadToEndAsync()
  $null = $p.StandardError.ReadToEndAsync()
  if (-not $p.WaitForExit(15000)) {
    $p.Kill()
    Write-Host "emacsclient timed out: $expr"
    return $null
  }
  if ($p.ExitCode -ne 0) { return $null }
  return $stdout.Result.Trim()
}
function Report($name) { Ec "(gui-test-report (quote $name))" | Out-Null }
function WaitFor([int] $seconds, [scriptblock] $cond) {
  for ($i = 0; $i -lt $seconds; $i++) {
    if (& $cond) { return $true }
    Start-Sleep 1
  }
  return $false
}
function Windows() { [Win]::Visible().GetEnumerator() | ForEach-Object { "  $($_.Key): $($_.Value)" } }
function BrowserShown() { [Win]::Visible().Values -contains 'Oz Browser' }

$Installer = (Resolve-Path $Installer).Path
Write-Host "Installing $Installer"
$p = Start-Process $Installer -Wait -PassThru -ArgumentList `
  '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-', "/LOG=`"$(Join-Path $out install.log)`""
if ($p.ExitCode -ne 0) { throw "The installer exited with $($p.ExitCode)" }

# Pick up what the installer put in the machine environment, as a new
# login session would.
$env:OZHOME = [Environment]::GetEnvironmentVariable('OZHOME', 'Machine')
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $env:OZHOME) { throw 'The installer did not set OZHOME' }
Write-Host "OZHOME = $env:OZHOME"
$oz = (Get-Command oz.exe).Source   # found through the PATH the installer set
Write-Host "oz.exe = $oz"
# The installer does not bundle Emacs: point Mozart at ours.
$env:OZEMACS = Join-Path $EmacsDir 'bin\runemacs.exe'

$work = Join-Path $env:RUNNER_TEMP 'oz-work'
New-Item -ItemType Directory -Force $work | Out-Null
Copy-Item (Join-Path $here 'test.oz') $work
$env:GUI_TEST_SERVER = Join-Path $work 'server\gui-test'
New-Item -ItemType Directory -Force (Split-Path $env:GUI_TEST_SERVER) | Out-Null
$harness = Join-Path $here 'harness.el'
Start-Process -FilePath $oz -WorkingDirectory $work -ArgumentList @('-l', "`"$harness`"", 'test.oz')

Write-Host 'Waiting for Emacs'
if (-not (WaitFor 90 { (Ec 't') -eq 't' })) {
  Shot '01-no-emacs'; Windows
  throw 'Emacs did not start'
}
Write-Host 'Waiting for the Oz compiler'
if (-not (WaitFor 120 { (Ec '(gui-test-ready)') -eq 't' })) {
  Shot '01-no-compiler'; Report '01-no-compiler'; Windows
  throw 'The Oz compiler did not connect'
}
Shot '01-started'; Report '01-started'

$selected = Ec '(gui-test-selected)'
Write-Host "selected buffer: $selected"
if ($selected -ne '"test.oz"') {
  Write-Host "::warning::Emacs opened $selected instead of test.oz; selecting test.oz"
  Ec '(gui-test-select-file)' | Out-Null
}

Write-Host 'Windows:'; Windows
$emacsWin = [Win]::Visible().GetEnumerator() |
  Where-Object { $_.Value -match 'emacs|test\.oz' } | Select-Object -First 1
if (-not $emacsWin) { throw 'No Emacs window found' }
if (-not [Win]::Focus($emacsWin.Key)) {
  Write-Host "::warning::could not bring '$($emacsWin.Value)' to the foreground"
}
Start-Sleep 1

Write-Host 'Typing C-. C-b'
$ctrl = 0x11; $period = 0xBE; $b = 0x42   # VK_CONTROL, VK_OEM_PERIOD, 'B'
[Win]::Key($ctrl, $false)
[Win]::Key($period, $false); [Win]::Key($period, $true)
Start-Sleep -Milliseconds 300
[Win]::Key($b, $false); [Win]::Key($b, $true)
[Win]::Key($ctrl, $true)
Start-Sleep 2
Shot '02-keys-sent'

if (WaitFor 90 { BrowserShown }) {
  Start-Sleep 3
  Shot '03-browser'; Report '03-browser'
  Write-Host 'The Oz Browser opened'
  exit 0
}

Shot '03-no-browser'; Report '03-no-browser'; Windows
if ((Ec '(gui-test-fed-p)') -eq 't') {
  Write-Host '::error::C-. C-b ran oz-feed-buffer, but no Browser window appeared'
} else {
  Write-Host '::error::the key presses did not run oz-feed-buffer; trying from inside Emacs'
  Ec '(gui-test-fallback)' | Out-Null
  if (WaitFor 60 { BrowserShown }) {
    Write-Host '::error::the Browser opens when Emacs replays C-. C-b itself: key delivery is at fault'
  }
  Shot '04-fallback'; Report '04-fallback'
}
exit 1
