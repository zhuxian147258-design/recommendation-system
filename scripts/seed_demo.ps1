# 造演示数据：多用户对多视频产生行为，便于 UserCF 找到相似邻居
param([string]$Base = 'http://127.0.0.1:8000')

$ErrorActionPreference = 'Stop'
function New-Session([string]$user, [string]$pwd) {
  $body = @{ username = $user; password = $pwd; name = $user } | ConvertTo-Json
  try {
    return Invoke-RestMethod -Uri "$Base/api/auth/register" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 15
  } catch {
    $login = @{ username = $user; password = $pwd } | ConvertTo-Json
    return Invoke-RestMethod -Uri "$Base/api/auth/login" -Method Post -ContentType 'application/json' -Body $login -TimeoutSec 15
  }
}

function Send-Event($token, [string]$item, [string]$action) {
  $b = @{ item_id = $item; action = $action; event_id = [guid]::NewGuid().ToString() } | ConvertTo-Json
  $h = @{ Authorization = "Bearer $token" }
  try {
    Invoke-RestMethod -Uri "$Base/api/events" -Method Post -ContentType 'application/json' -Headers $h -Body $b -TimeoutSec 15 | Out-Null
    return $true
  } catch {
    Write-Warning ("event {0}/{1} failed: {2}" -f $item, $action, $_.Exception.Message)
    return $false
  }
}

$plan = [ordered]@{
  'user_a' = @{ 'v001' = @('view','complete','like','favorite'); 'v002' = @('view','like') }
  'user_b' = @{ 'v001' = @('view','like'); 'v002' = @('view','complete','favorite'); 'v003' = @('view') }
  'user_c' = @{ 'v002' = @('view','like'); 'v004' = @('view','complete','favorite') }
  'user_d' = @{ 'v001' = @('view'); 'v005' = @('view','like') }
  'user_e' = @{ 'v003' = @('view','complete','like'); 'v006' = @('view') }
  'user_f' = @{ 'v004' = @('view','like'); 'v006' = @('view','complete','favorite') }
  'demo_user' = @{ 'v001' = @('view','complete','like'); 'v002' = @('view','favorite') }
}

$total = 0
foreach ($user in $plan.Keys) {
  $s = New-Session $user 'demo12345'
  foreach ($item in $plan[$user].Keys) {
    foreach ($action in $plan[$user][$item]) {
      if (Send-Event $s.token $item $action) { $total++ }
    }
  }
  Write-Host ("{0}: user_id={1} ok" -f $user, $s.user.id)
}
Write-Host "events accepted: $total"
