# Disable Firefox Nova on Windows

This PowerShell script turns off Nova in Firefox's browser chrome, New Tab page, and built-in PDF viewer. It uses two Firefox AutoConfig files and applies to every profile that uses the selected installation. Tested with Firefox 162.0 from Mozilla on Windows. The effect depends on Firefox still shipping the old UI. [Mozilla AutoConfig documentation](https://support.mozilla.org/en-US/kb/customizing-firefox-using-autoconfig) · [Firefox 162 preference lock](https://bugzilla.mozilla.org/show_bug.cgi?id=2082898)

## Install

1. On this repository page, click **Code → Download ZIP**, then extract it. You can [read the script](Disable-FirefoxNova.ps1) before running it.
2. Fully quit Firefox using **☰ → Exit**.
3. Open **Windows PowerShell** as administrator. Change to the folder where you extracted the script. Replace the example path with your own.

   ~~~powershell
   cd "C:\path\to\firefox-disable-nova-main"
   ~~~

4. Run the script and reopen Firefox. The execution-policy setting applies to this PowerShell process only.

   ~~~powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Disable-FirefoxNova.ps1
   ~~~

5. To check it, open `about:config` and search for `nova`. These three preferences should be `false`.

   - `browser.nova.enabled`
   - `browser.newtabpage.activity-stream.nova.enabled`
   - `pdfjs.enableNova`

If Firefox is installed somewhere else or you have several installations, give the script the folder containing the intended `firefox.exe`. Microsoft Store installations are outside this guide's scope.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Disable-FirefoxNova.ps1 -FirefoxDir "D:\Apps\Firefox"
~~~

## Undo

Fully quit Firefox. From the same administrator PowerShell window and script folder, run the command below, then reopen Firefox. Include the same `-FirefoxDir` if you used one during installation.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Disable-FirefoxNova.ps1 -Undo
~~~

Undo removes the two AutoConfig files. Firefox can retain values that AutoConfig previously saved to your profile. If a Nova preference is still `false` and editable, use its **Reset** button in `about:config` to return it to Firefox's default.

## What gets installed

- `defaults\pref\disable-nova.js` tells Firefox to load the configuration at startup.
- `disable-nova.cfg` unlocks the two locked Nova preferences and sets all three Nova preferences to `false`.

You can run the installer again if a Firefox update removes the files. The installer stops if it finds a different AutoConfig loader or a conflicting file at either destination.
