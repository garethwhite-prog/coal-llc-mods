param(
    [string]$SteamGameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC\Coal LLC",
    [string]$UserDataDir  = "C:\Users\garet\AppData\Roaming\Godot\app_userdata\Coal LLC",
    [string]$DumpDir      = ""
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (-not ("GodotHookBuilder" -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

public static class GodotHookBuilder {
    public static uint StringHash(string s) {
        unchecked {
            uint h = 5381;
            foreach (char c in s) { h = ((h << 5) + h) + (uint)c; }
            return h;
        }
    }

    public static string DetectIndent(string src) {
        int tabs = 0, spaces = 0, minTab = 999, minSpace = 999;
        foreach (string rawLine in src.Split('\n')) {
            string line = rawLine.TrimEnd('\r');
            if (string.IsNullOrWhiteSpace(line)) continue;
            int sp = 0, tb = 0, i = 0;
            while (i < line.Length && (line[i] == ' ' || line[i] == '\t')) {
                if (line[i] == ' ') sp++; else tb++;
                i++;
            }
            if (sp == 0 && tb == 0) continue;
            if (sp > 0 && tb == 0) { spaces++; if (sp < minSpace) minSpace = sp; }
            else if (tb > 0 && sp == 0) { tabs++; if (tb < minTab) minTab = tb; }
        }
        if (tabs > spaces) return new string('\t', minTab == 999 ? 1 : minTab);
        if (spaces > 0) return new string(' ', minSpace == 999 ? 4 : minSpace);
        return "\t";
    }

    public static int FindClosingParen(string text, int openIdx) {
        int depth = 0;
        char quote = '\0';
        for (int i = openIdx; i < text.Length; i++) {
            char c = text[i];
            if (quote != '\0') {
                if (c == quote && (i == 0 || text[i - 1] != '\\')) quote = '\0';
                continue;
            }
            if (c == '"' || c == '\'') { quote = c; continue; }
            if (c == '(') depth++;
            else if (c == ')') {
                depth--;
                if (depth == 0) return i;
            }
        }
        return -1;
    }

    public static int FindHeaderColon(string text, int afterParenIdx) {
        char quote = '\0';
        bool inComment = false;
        for (int i = afterParenIdx; i < text.Length; i++) {
            char c = text[i];
            if (inComment) {
                if (c == '\n') inComment = false;
                continue;
            }
            if (quote != '\0') {
                if (c == quote && (i == 0 || text[i - 1] != '\\')) quote = '\0';
                continue;
            }
            if (c == '#') { inComment = true; continue; }
            if (c == '"' || c == '\'') { quote = c; continue; }
            if (c == ':') return i;
        }
        return -1;
    }

    public static int FindFuncBodyEnd(string text, int bodyStartIdx) {
        int pos = bodyStartIdx;
        int nl = text.IndexOf('\n', pos);
        if (nl == -1) return text.Length;
        pos = nl + 1;
        while (pos < text.Length) {
            int nextNl = text.IndexOf('\n', pos);
            int lineEnd = nextNl == -1 ? text.Length : nextNl;
            string line = text.Substring(pos, lineEnd - pos).TrimEnd('\r');
            if (line.Length > 0 && line[0] != ' ' && line[0] != '\t' && line[0] != '#') {
                return pos;
            }
            if (nextNl == -1) return text.Length;
            pos = nextNl + 1;
        }
        return text.Length;
    }

    public static string ExtractArgNames(string paramsStr) {
        if (string.IsNullOrWhiteSpace(paramsStr)) return "";
        var names = new List<string>();
        int depth = 0;
        char quote = '\0';
        var cur = new StringBuilder();
        for (int i = 0; i < paramsStr.Length; i++) {
            char c = paramsStr[i];
            if (quote != '\0') {
                cur.Append(c);
                if (c == quote && (i == 0 || paramsStr[i - 1] != '\\')) quote = '\0';
                continue;
            }
            if (c == '"' || c == '\'') { quote = c; cur.Append(c); }
            else if (c == '(' || c == '[' || c == '{') { depth++; cur.Append(c); }
            else if (c == ')' || c == ']' || c == '}') { if (depth > 0) depth--; cur.Append(c); }
            else if (c == ',' && depth == 0) {
                string nm = cur.ToString().Split(':')[0].Split('=')[0].Trim();
                if (nm.Length > 0) names.Add(nm);
                cur.Clear();
            } else {
                cur.Append(c);
            }
        }
        string lastNm = cur.ToString().Split(':')[0].Split('=')[0].Trim();
        if (lastNm.Length > 0) names.Add(lastNm);
        return string.Join(", ", names);
    }

    public static string ProcessScript(string resPath, string src, IEnumerable<string> methods) {
        src = src.Replace("\r\n", "\n");
        uint classHash = StringHash(resPath);
        string fullPrefix = "vanilla_" + classHash.ToString() + "_";
        string indent = DetectIndent(src);
        var additions = new StringBuilder();
        var done = new HashSet<string>();

        foreach (string mName in methods) {
            if (string.IsNullOrWhiteSpace(mName) || done.Contains(mName)) continue;
            var rx = new Regex(@"(?m)^(static\s+)?(func\s+" + Regex.Escape(mName) + @"\s*\()");
            var match = rx.Match(src);
            if (!match.Success) continue;

            bool isStatic = match.Groups[1].Success;
            int funcKeywordIdx = match.Groups[2].Index;
            int openParenIdx = match.Groups[2].Index + match.Groups[2].Length - 1;
            int closeParenIdx = FindClosingParen(src, openParenIdx);
            if (closeParenIdx == -1) continue;
            int colonIdx = FindHeaderColon(src, closeParenIdx + 1);
            if (colonIdx == -1) continue;
            int bodyStartIdx = colonIdx + 1;
            int bodyEndIdx = FindFuncBodyEnd(src, bodyStartIdx);

            string rawParams = src.Substring(openParenIdx + 1, closeParenIdx - openParenIdx - 1).Trim().Replace("\n", " ").Replace("\t", " ");
            string argNames = ExtractArgNames(rawParams);

            string zone = src.Substring(closeParenIdx + 1, colonIdx - (closeParenIdx + 1));
            int commentIdx = zone.IndexOf('#');
            if (commentIdx >= 0) zone = zone.Substring(0, commentIdx);
            bool isVoid = Regex.IsMatch(zone, @"\bvoid\b");
            string retType = "";
            int arrowIdx = zone.IndexOf("->");
            if (arrowIdx >= 0) {
                string rt = zone.Substring(arrowIdx + 2).Trim();
                if (rt != "void") retType = rt;
            }
            bool canReturn = (mName != "_init") && (!isVoid);

            string bodyText = src.Substring(bodyStartIdx, bodyEndIdx - bodyStartIdx);
            bool isAsync = Regex.IsMatch(bodyText, @"\bawait\b");
            string fixedBody = Regex.Replace(bodyText, @"\bsuper(?=\s*\()", "super." + mName);
            if (fixedBody != bodyText) {
                src = src.Substring(0, bodyStartIdx) + fixedBody + src.Substring(bodyEndIdx);
            }

            // Replace func <mName>( with func vanilla_<hash>_<mName>(
            int funcHeadLen = (openParenIdx + 1) - funcKeywordIdx;
            src = src.Substring(0, funcKeywordIdx) + "func " + fullPrefix + mName + "(" + src.Substring(openParenIdx + 1);

            uint hookId = StringHash(resPath + mName);
            string staticStr = isStatic ? "static " : "";
            string retTypeStr = string.IsNullOrEmpty(retType) ? "" : (" -> " + retType);
            string returnStr = canReturn ? "return " : "";
            string awaitStr = isAsync ? "await " : "";
            string asyncStr = isAsync ? "_async" : "";

            additions.Append("\n\n");
            additions.AppendFormat("{0}func {1}({2}){3}:\n{4}{5}{6}_ModLoaderHooks.call_hooks{7}({8}{1}, [{9}], {10})\n",
                staticStr, mName, rawParams, retTypeStr, indent, returnStr, awaitStr, asyncStr, fullPrefix, argNames, hookId);
            done.Add(mName);
        }

        if (additions.Length > 0) {
            src = src + "\n\n# ModLoader Hooks - The following code has been automatically added by the Godot Mod Loader.\n" + additions.ToString();
        }
        return src;
    }
}
"@
}

$modsDir  = Join-Path $SteamGameDir "mods"
$dumpDir  = if ($DumpDir) { $DumpDir } else { Join-Path $SteamGameDir "_dump" }
$hooksZip = Join-Path $SteamGameDir "mod-hooks.zip"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $dumpDir)) {
    Write-Warning "No _dump directory at $dumpDir; skipping pre-baked mod-hooks.zip (SafeModHookPacker in AIO will build on launch)."
    exit 0
}

# Build exact case-sensitive res:// path lookup from _dump so case-sensitive Godot VFS paths & hashes match 100%
$exactRelByLower = @{}
Get-ChildItem $dumpDir -Recurse -File -Filter "*.gd" | ForEach-Object {
    $relExact = $_.FullName.Substring($dumpDir.Length + 1).Replace('\', '/')
    if (-not $relExact.StartsWith(".")) {
        $exactRelByLower[$relExact.ToLowerInvariant()] = $relExact
    }
}

# 1. Scan all active .zip archives in Coal LLC\mods\ for .hooks.gd files
$hookMethodsByTarget = [ordered]@{}

function Register-HookMethods([string]$rawTargetRel, [string]$hookSourceCode) {
    $keyLower = $rawTargetRel.ToLowerInvariant()
    if (-not $exactRelByLower.ContainsKey($keyLower)) {
        return
    }
    $targetResPath = "res://" + $exactRelByLower[$keyLower]
    if (-not $hookMethodsByTarget.Contains($targetResPath)) {
        $hookMethodsByTarget[$targetResPath] = New-Object System.Collections.Generic.List[string]
    }
    $list = $hookMethodsByTarget[$targetResPath]
    $rxFunc = [regex]'(?m)^func\s+([A-Za-z0-9_]+)\s*\(\s*chain\b'
    foreach ($m in $rxFunc.Matches($hookSourceCode)) {
        $fn = $m.Groups[1].Value
        if (-not $list.Contains($fn)) { $list.Add($fn) }
    }
}

$zipFiles = Get-ChildItem $modsDir -Filter "*.zip" | Sort-Object Name
foreach ($zf in $zipFiles) {
    $za = [System.IO.Compression.ZipFile]::OpenRead($zf.FullName)
    try {
        foreach ($e in $za.Entries) {
            if ($e.FullName.EndsWith(".hooks.gd")) {
                $idxExt = $e.FullName.IndexOf("/extensions/")
                if ($idxExt -ge 0) {
                    $sr = New-Object System.IO.StreamReader($e.Open(), [System.Text.Encoding]::UTF8)
                    $hookSrc = $sr.ReadToEnd()
                    $sr.Dispose()
                    $relAfterExt = $e.FullName.Substring($idxExt + "/extensions/".Length)
                    $rawTargetRel = ($relAfterExt -replace '\.hooks\.gd$', '.gd')
                    Register-HookMethods $rawTargetRel $hookSrc
                }
            }
        }
    } finally {
        $za.Dispose()
    }
}

# 2. Build complete mod-hooks.zip from pristine _dump scripts
$tmpHooks = "$hooksZip.tmp"
if (Test-Path $tmpHooks) { Remove-Item $tmpHooks -Force }
$fs = [System.IO.File]::Create($tmpHooks)
$outZip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
$packedScripts = 0

try {
    foreach ($targetRes in $hookMethodsByTarget.Keys) {
        $rel = $targetRes.Substring("res://".Length)
        $vanillaPath = Join-Path $dumpDir ($rel.Replace('/', '\'))
        if (-not (Test-Path $vanillaPath)) {
            Write-Warning "Vanilla script not found in _dump: $vanillaPath"
            continue
        }
        $rawSrc = [System.IO.File]::ReadAllText($vanillaPath, [System.Text.Encoding]::UTF8)
        $methods = $hookMethodsByTarget[$targetRes]
        $processed = [GodotHookBuilder]::ProcessScript($targetRes, $rawSrc, $methods)

        $e1 = $outZip.CreateEntry($rel, [System.IO.Compression.CompressionLevel]::Optimal)
        $s1 = $e1.Open()
        $b1 = $utf8NoBom.GetBytes($processed)
        $s1.Write($b1, 0, $b1.Length)
        $s1.Dispose()

        $remapText = "[remap]`n`npath=`"$targetRes`"`n"
        $dumpRemap = "$vanillaPath.remap"
        if (Test-Path $dumpRemap) {
            $remapText = ([System.IO.File]::ReadAllText($dumpRemap, [System.Text.Encoding]::UTF8)).Replace(".gdc", ".gd")
        }
        $e2 = $outZip.CreateEntry("$rel.remap", [System.IO.Compression.CompressionLevel]::Optimal)
        $s2 = $e2.Open()
        $b2 = $utf8NoBom.GetBytes($remapText)
        $s2.Write($b2, 0, $b2.Length)
        $s2.Dispose()

        $packedScripts++
    }
} finally {
    $outZip.Dispose()
    $fs.Dispose()
}

if (Test-Path $hooksZip) { Remove-Item $hooksZip -Force }
Move-Item $tmpHooks $hooksZip -Force

# Verify generated mod-hooks.zip central directory integrity
$vZa = [System.IO.Compression.ZipFile]::OpenRead($hooksZip)
$vCount = $vZa.Entries.Count
$vZa.Dispose()

Write-Host "PRE-BAKED VALID mod-hooks.zip: $packedScripts hooked scripts ($vCount zip entries, $([math]::Round((Get-Item $hooksZip).Length / 1KB, 1)) KB)!"
