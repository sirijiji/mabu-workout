# Regenerates the six short voice cues in Android res/raw.
# Requires Windows SAPI (Microsoft Zira Desktop) and ffmpeg on PATH.
# The clips are trimmed of leading/trailing silence and encoded as mono
# 16 kHz OGG Opus at 8 kbps so the whole set stays under 8 KB.
param(
  [string]$OutDir = (Join-Path $PSScriptRoot '..\android\app\src\main\res\raw')
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$phrases = [ordered]@{
  hold           = 'Hold'
  halfway        = 'Halfway'
  ten_seconds    = 'Ten seconds'
  target_reached = 'Target reached'
  new_record     = 'New record'
  rest_over      = 'Rest over'
}

Add-Type -AssemblyName System.Speech
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
  $synth.SelectVoice('Microsoft Zira Desktop')
  $synth.Rate = -1
  $synth.Volume = 100

  $tmp = Join-Path ([System.IO.Path]::GetTempPath()) 'mabu-audio-cues'
  New-Item -ItemType Directory -Force -Path $tmp | Out-Null

  $filter = 'silenceremove=start_periods=1:start_duration=0:start_threshold=-45dB,' +
            'areverse,silenceremove=start_periods=1:start_duration=0:start_threshold=-45dB,' +
            'areverse,aresample=16000'

  foreach ($name in $phrases.Keys) {
    $wav = Join-Path $tmp "$name.wav"
    $oga = Join-Path $OutDir "$name.ogg"
    $synth.SetOutputToWaveFile($wav)
    $synth.Speak($phrases[$name])
    $synth.SetOutputToNull()
    & ffmpeg -hide_banner -loglevel error -y -i $wav -af $filter `
      -ac 1 -ar 16000 -c:a libopus -b:a 8k -application voip -frame_duration 20 $oga
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for $name" }
  }
} finally {
  $synth.Dispose()
}

$total = (Get-ChildItem $OutDir -Filter '*.ogg' | Measure-Object Length -Sum).Sum
Write-Output ("Wrote {0} clips, {1} bytes total" -f $phrases.Count, $total)
