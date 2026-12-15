param([string]$Dir)
$t=[IO.File]::ReadAllText("$Dir\index.html",[Text.Encoding]::UTF8) -replace "`r`n","`n"
$sha=[Security.Cryptography.SHA256]::Create()
$h=[regex]::Matches($t,'(?s)<script>(.*?)</script>') | ForEach-Object { "'sha256-"+[Convert]::ToBase64String($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($_.Groups[1].Value)))+"'" }
$csp="default-src 'self'; script-src 'self' $($h -join ' ') https://accounts.google.com/gsi/client; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com https://accounts.google.com/gsi/style; font-src https://fonts.gstatic.com; img-src 'self' data: https://*.googleusercontent.com; connect-src 'self' https://api.bcb.gov.br https://accounts.google.com/gsi/ https://script.google.com https://script.googleusercontent.com; frame-src https://accounts.google.com/gsi/; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; object-src 'none'; upgrade-insecure-requests"
$json=@"
{
  "headers": [
    {
      "source": "/(.*)",
      "headers": [
        { "key": "Content-Security-Policy", "value": "$csp" },
        { "key": "X-Content-Type-Options", "value": "nosniff" },
        { "key": "X-Frame-Options", "value": "DENY" },
        { "key": "Referrer-Policy", "value": "strict-origin-when-cross-origin" },
        { "key": "Permissions-Policy", "value": "camera=(), microphone=(self), geolocation=(), payment=(), usb=(), browsing-topics=()" },
        { "key": "Cross-Origin-Opener-Policy", "value": "same-origin-allow-popups" },
        { "key": "Strict-Transport-Security", "value": "max-age=63072000; includeSubDomains" }
      ]
    },
    {
      "source": "/painel(.*)",
      "headers": [
        { "key": "X-Robots-Tag", "value": "noindex, nofollow" },
        { "key": "Cache-Control", "value": "no-store" }
      ]
    }
  ]
}
"@
[IO.File]::WriteAllText("$Dir\vercel.json",$json,(New-Object Text.UTF8Encoding $false))
$json | ConvertFrom-Json | Out-Null
"ok: $($h.Count) hashes"
