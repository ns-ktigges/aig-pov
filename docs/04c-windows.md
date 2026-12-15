# 4c. Running the dry run on Windows

The script and the curl commands both work on Windows. The script is Python and runs as-is. The curl commands in [CURL_CHEATSHEET.md](../CURL_CHEATSHEET.md) are written for bash or zsh, so on Windows you either run them in **Git Bash** (or WSL), where they work unchanged, or use the PowerShell versions below.

## Run the script

You need Python 3.9 or newer. In PowerShell, from the project folder:

```powershell
py -3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
copy .env.example .env
notepad .env
python aig_demo.py 1
```

- If activation is blocked, run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned` first. It applies to that window only.
- Edit `.env` in Notepad or VS Code and save it as UTF-8. Don't create it with `echo >` in PowerShell, which can write UTF-16.
- The script reads `.env` itself, so you don't need to load it into the shell to run `aig_demo.py`.
- Use Windows Terminal if you can. The script draws with box characters and colors.
- `python aig_demo.py` opens the menu, `python aig_demo.py all` runs everything.

## Load `.env` for the curl commands

On macOS, Linux, Git Bash and WSL, this loads every setting in `.env` into your shell so the curls can use `$AIG_BASE_URL`, `$AIG_API_KEY` and the rest:

```sh
set -a; source .env; set +a
```

- `set -a` turns on auto-export, so every variable that gets set is also exported.
- `source .env` runs the file, which sets each `KEY=value` line.
- `set +a` turns auto-export back off.
- Run it from the project folder, in the same window you run the curls in. It lasts until you close the window.
- Values with spaces or special characters need quotes in `.env`. The values in `.env.example` don't.

The PowerShell equivalent, from the project folder:

```powershell
Get-Content .env | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith('#') -and $line.Contains('=')) {
        $name, $value = $line -split '=', 2
        Set-Item -Path "Env:$($name.Trim())" -Value $value.Trim().Trim('"').Trim("'")
    }
}
$env:AIG_BASE_URL    # check it worked
```

In PowerShell, a variable is `$env:AIG_BASE_URL` instead of `$AIG_BASE_URL`.

## curl in PowerShell

In Windows PowerShell 5.1, `curl` is an alias for a different command. Always type **`curl.exe`**. The bash quoting in the cheat sheet also breaks in PowerShell, so send the JSON body from a file. This helper wraps that:

```powershell
function Invoke-Aig {
    param([string]$Path, [string]$Slug, [string]$Json, [string[]]$Extra = @())
    $file = Join-Path $env:TEMP 'aig-body.json'
    [System.IO.File]::WriteAllText($file, $Json)
    $curlArgs = @('-sk', "$($env:AIG_BASE_URL)$Path",
                  '-H', 'Content-Type: application/json',
                  '-H', "x-ns-aig-apikey: $($env:AIG_API_KEY)",
                  '-H', "x-ns-aig-slug: $Slug",
                  '-d', "@$file",
                  '-w', "`nHTTP %{http_code}`n")
    foreach ($h in $Extra) { $curlArgs += @('-H', $h) }
    & curl.exe @curlArgs
}
```

Local LLM, baseline:

```powershell
Invoke-Aig -Path '/v1/chat/completions' -Slug $env:AIG_PROVIDER_SLUG `
  -Json ('{"model":"' + $env:MODEL_ID + '","max_tokens":120,"messages":[{"role":"user","content":"Say hello."}]}')
```

Claude, baseline:

```powershell
Invoke-Aig -Path '/v1/messages' -Slug $env:AIG_CLAUDE_SLUG -Extra 'anthropic-version: 2023-06-01' `
  -Json ('{"model":"' + $env:AIG_CLAUDE_MODEL + '","max_tokens":120,"messages":[{"role":"user","content":"Say hello."}]}')
```

Gemini, baseline:

```powershell
Invoke-Aig -Path "/v1beta/models/$($env:AIG_GEMINI_MODEL):generateContent" -Slug $env:AIG_GEMINI_SLUG `
  -Json '{"contents":[{"role":"user","parts":[{"text":"Say hello."}]}],"generationConfig":{"maxOutputTokens":120}}'
```

For the DLP, guardrail and response tests, reuse the same call and swap in the prompt text from the cheat sheet.

LM Studio directly:

```powershell
curl.exe -s "$($env:LOCAL_LLM_HOST)/v1/models" -H "Authorization: Bearer $($env:LOCAL_LLM_API_KEY)"
```

## Windows problems

| Symptom | Fix |
|---|---|
| Strange characters or `←[1m` in the output | Use Windows Terminal. To turn colors off, run `$env:NO_COLOR = 1` |
| `ModuleNotFoundError: No module named 'requests'` | The virtual environment isn't active, or the install didn't run. Activate it and rerun `python -m pip install -r requirements.txt` |
| `curl` prints a security warning or odd output | PowerShell is using its own `curl` alias. Use `curl.exe` |
| Certificate or SSL error | Set `AIG_VERIFY_TLS=false` in `.env`, or point `AIG_CA_BUNDLE` at your CA file, for example `AIG_CA_BUNDLE=C:\certs\aig-ca.pem` |
| Calls to the gateway time out on a corporate laptop | A system proxy may be catching them. Set `NO_PROXY` to the gateway's address, for example `$env:NO_PROXY = 'aig.lab.example'` |
| The first key in `.env` isn't picked up | The file was saved with a different encoding. Resave it as UTF-8 |

Run `python aig_demo.py 1` on the Windows machine as the first check.

Next: [Block all other AI](05-block-all-other-ai.md)
