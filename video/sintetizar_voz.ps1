$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Speech

$carpeta = Split-Path -Parent $MyInvocation.MyCommand.Path
$escenas = Get-Content (Join-Path $carpeta "guion.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$salida = Join-Path $carpeta "assets\voz"
New-Item -ItemType Directory -Force $salida | Out-Null

$voz = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voz.SelectVoice("Microsoft Helena Desktop")
$voz.Rate = -1
$voz.Volume = 100

foreach ($escena in $escenas) {
    $archivo = Join-Path $salida ($escena.id + ".wav")
    $voz.SetOutputToWaveFile($archivo)
    $voz.Speak($escena.texto)
    $voz.SetOutputToNull()
    Write-Output ("{0} -> {1}" -f $escena.id, $archivo)
}
$voz.Dispose()
