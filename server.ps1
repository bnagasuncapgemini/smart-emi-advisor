# Simple, robust static web server for Open Agentic Website (with built-in BYOK Mock Endpoint)
$port = 8080
$root = (Get-Location).Path

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Prefixes.Add("http://127.0.0.1:$port/")

try {
    $listener.Start()
    Write-Host "Server listening at http://localhost:$port/ and http://127.0.0.1:$port/ [Root: $root]"
} catch {
    Write-Error "Failed to start HttpListener: $_"
    exit 1
}

$mimeTypes = @{
    ".html" = "text/html; charset=utf-8"
    ".htm"  = "text/html; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".png"  = "image/png"
    ".jpg"  = "image/jpeg"
    ".svg"  = "image/svg+xml"
    ".ico"  = "image/x-icon"
}

while ($listener.IsListening) {
    try {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response

        $rawUrl = $request.RawUrl.Split('?')[0]

        # Handle CORS headers for all incoming requests
        $response.AddHeader("Access-Control-Allow-Origin", "*")
        $response.AddHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS, HEAD")
        $response.AddHeader("Access-Control-Allow-Headers", "Content-Type, Authorization, X-Requested-With")

        if ($request.HttpMethod -eq "OPTIONS") {
            $response.StatusCode = 204
            $response.Close()
            continue
        }

        # Built-in OpenAI-compatible mock endpoint for BYOK testing without a real key
        if ($rawUrl -eq "/v1/chat/completions" -and $request.HttpMethod -eq "POST") {
            $authHeader = $request.Headers["Authorization"]
            $reader = New-Object System.IO.StreamReader($request.InputStream, [System.Text.Encoding]::UTF8)
            $requestBody = $reader.ReadToEnd()
            $reader.Close()

            $tokenDisplay = if ($authHeader) { $authHeader } else { "No Authorization Header" }
            $maskedToken = if ($tokenDisplay.Length -gt 15) { $tokenDisplay.Substring(0, 11) + "..." + $tokenDisplay.Substring($tokenDisplay.Length - 4) } else { $tokenDisplay }

            $aiAdvice = @"
[Live Response via BYOK Endpoint: /v1/chat/completions]

• BYOK Authentication Verified:
  Your browser securely transmitted your custom credentials: $maskedToken
  Endpoint reached: http://localhost:8080/v1
  Source: Browser localStorage ('oaw_api_key' & 'oaw_base_url')

• Synthesized Multi-Agent Assessment:
  1. Intake & Calculation Audit: Hand-off between intake_coordinator and emi_calculator_agent successfully validated all allowed_fields.
  2. Financial Health Verdict: Risk checks and amortization math have been executed. Compare your combined debt against the 40% income ceiling to determine prudent borrowing capacity.
  3. Strategic Guidance: Ensure monthly repayments remain comfortably buffered to preserve financial liquidity and optimize lifetime interest expense.
"@

            $responseObj = @{
                id = "chatcmpl-" + [System.Guid]::NewGuid().ToString("N").Substring(0, 12)
                object = "chat.completion"
                created = [int][double]::Parse((Get-Date -UFormat %s))
                model = "mock-byok-llm"
                choices = @(
                    @{
                        index = 0
                        message = @{
                            role = "assistant"
                            content = $aiAdvice
                        }
                        finish_reason = "stop"
                    }
                )
            }

            $jsonStr = $responseObj | ConvertTo-Json -Depth 5
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($jsonStr)
            $response.ContentType = "application/json; charset=utf-8"
            $response.ContentLength64 = $bytes.Length
            $response.StatusCode = 200
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
            $response.Close()
            Write-Host "[$([DateTime]::Now.ToString('HH:mm:ss'))] 200 POST /v1/chat/completions (BYOK Key Verified: $maskedToken)"
            continue
        }

        # Static File Serving
        if ($rawUrl -eq "/" -or $rawUrl -eq "") {
            $relPath = "index.html"
        } else {
            $relPath = $rawUrl.TrimStart('/')
        }

        # Prevent directory traversal
        $fullPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($root, $relPath))
        if (-not $fullPath.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
            $response.StatusCode = 403
            $response.Close()
            continue
        }

        if (Test-Path -Path $fullPath -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
            $mime = if ($mimeTypes.ContainsKey($ext)) { $mimeTypes[$ext] } else { "application/octet-stream" }
            $response.ContentType = $mime
            
            $bytes = [System.IO.File]::ReadAllBytes($fullPath)
            $response.ContentLength64 = $bytes.Length
            $response.StatusCode = 200
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
            Write-Host "[$([DateTime]::Now.ToString('HH:mm:ss'))] 200 $($request.HttpMethod) $rawUrl ($($bytes.Length) bytes, $mime)"
        } else {
            $response.StatusCode = 404
            $errBytes = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $rawUrl")
            $response.ContentLength64 = $errBytes.Length
            $response.ContentType = "text/plain; charset=utf-8"
            $response.OutputStream.Write($errBytes, 0, $errBytes.Length)
            Write-Host "[$([DateTime]::Now.ToString('HH:mm:ss'))] 404 $($request.HttpMethod) $rawUrl"
        }
        $response.Close()
    } catch {
        Write-Host "Error handling request: $_"
    }
}
