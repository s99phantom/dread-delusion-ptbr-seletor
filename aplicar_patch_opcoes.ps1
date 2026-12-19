param(
    [string]$GameRoot = "."
)

$ErrorActionPreference = "Stop"
$GameRoot = (Resolve-Path $GameRoot).Path
$WinDir   = Join-Path $GameRoot "windows_content"
$DataDir  = Join-Path $WinDir "Dread Delusion_Data"
$GaPath   = Join-Path $WinDir "GameAssembly.dll"
$LvlPath  = Join-Path $DataDir "level1"
$BakDir   = Join-Path $GameRoot "Backup_Seletor_Idioma"

Write-Host "========================================================================"
Write-Host "  DREAD DELUSION - SELETOR DE IDIOMA NATIVO NAS OPCOES (PT-BR / EN)"
Write-Host "========================================================================"
Write-Host ""

if (Get-Process -Name "Dread Delusion" -ErrorAction SilentlyContinue) {
    Write-Host "[AVISO] O jogo 'Dread Delusion.exe' esta aberto! Feche o jogo primeiro." -ForegroundColor Yellow
    exit 1
}

if (-not (Test-Path $GaPath) -or -not (Test-Path $LvlPath)) {
    Write-Host "[ERRO] Arquivos do jogo nao encontrados em: $WinDir" -ForegroundColor Red
    Write-Host "Extraia este script na pasta raiz do Dread Delusion (onde fica 'windows_content')."
    exit 1
}

Write-Host "  [1] Ativar seletor de idioma nas Opcoes (Automatico / PT-BR / English)"
Write-Host "  [2] Restaurar arquivos originais do backup"
Write-Host "  [0] Sair"
Write-Host ""
$choice = Read-Host "Escolha uma opcao (1, 2 ou 0)"

if ($choice -eq "0") { exit 0 }

if ($choice -eq "2") {
    $bakGa  = Join-Path $BakDir "GameAssembly.dll"
    $bakLvl = Join-Path $BakDir "level1"
    if (-not (Test-Path $bakGa) -or -not (Test-Path $bakLvl)) {
        Write-Host "[ERRO] Backup nao encontrado em: $BakDir" -ForegroundColor Red
        exit 1
    }
    Copy-Item -LiteralPath $bakGa  -Destination $GaPath  -Force
    Copy-Item -LiteralPath $bakLvl -Destination $LvlPath -Force
    Write-Host "[OK] Arquivos originais restaurados com sucesso!" -ForegroundColor Green
    exit 0
}

if ($choice -ne "1") {
    Write-Host "Opcao invalida." -ForegroundColor Yellow
    exit 1
}

function HexToBytes([string]$hex) {
    $bytes = New-Object byte[] ($hex.Length / 2)
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        $bytes[$i] = [Convert]::ToByte($hex.Substring($i * 2, 2), 16)
    }
    return $bytes
}

function BytesMatch([byte[]]$buf, [int]$off, [byte[]]$expected) {
    if ($off + $expected.Length -gt $buf.Length) { return $false }
    for ($i = 0; $i -lt $expected.Length; $i++) {
        if ($buf[$off + $i] -ne $expected[$i]) { return $false }
    }
    return $true
}

# Create backup only once
if (-not (Test-Path $BakDir)) {
    New-Item -ItemType Directory -Path $BakDir | Out-Null
}
$bakGa  = Join-Path $BakDir "GameAssembly.dll"
$bakLvl = Join-Path $BakDir "level1"
if (-not (Test-Path $bakGa))  { Copy-Item -LiteralPath $GaPath  -Destination $bakGa  }
if (-not (Test-Path $bakLvl)) { Copy-Item -LiteralPath $LvlPath -Destination $bakLvl }

# Always patch from clean backup
$gaBytes = [System.IO.File]::ReadAllBytes($bakGa)

# Supports both Steam build and GOG/Standalone build (Unity 2022.3.60f1)
$profiles = @(
    @{
        Name = "Steam (Unity 2022.3.60f1)"
        Patches = @(
            @{ CheckOff = 0x408A99; Expected = "4533c033d2e89dc86e01"; PatchOff = 0x408A9C; Replace = "b201" },
            @{ CheckOff = 0x407A3B; Expected = "4533c033d2e8fbd86e01"; PatchOff = 0x407A3E; Replace = "b201" },
            @{ CheckOff = 0x4085F0; Expected = "40534883ec20";         PatchOff = 0x4085F0; Replace = "b801000000c3" },
            @{ CheckOff = 0x406934; Expected = "e82778d2008d50ff";     PatchOff = 0x406934; Replace = "ba01000000909090" }
        )
    },
    @{
        Name = "Standalone/GOG (Unity 2022.3.60f1)"
        Patches = @(
            @{ CheckOff = 0x408B79; Expected = "4533c033d2e81dc96e01"; PatchOff = 0x408B7C; Replace = "b201" },
            @{ CheckOff = 0x407A2B; Expected = "4533c033d2e86bda6e01"; PatchOff = 0x407A2E; Replace = "b201" },
            @{ CheckOff = 0x4086D0; Expected = "40534883ec20";         PatchOff = 0x4086D0; Replace = "b801000000c3" },
            @{ CheckOff = 0x4068A4; Expected = "e8177ad2008d50ff";     PatchOff = 0x4068A4; Replace = "ba01000000909090" }
        )
    }
)

$matchedProfile = $null
foreach ($prof in $profiles) {
    $allOk = $true
    foreach ($p in $prof.Patches) {
        if (-not (BytesMatch $gaBytes $p.CheckOff (HexToBytes $p.Expected))) {
            $allOk = $false
            break
        }
    }
    if ($allOk) {
        $matchedProfile = $prof
        break
    }
}

if ($null -eq $matchedProfile) {
    Write-Host "[ERRO] Versao de GameAssembly.dll incompativel com os perfis conhecidos. Nada foi alterado." -ForegroundColor Red
    exit 1
}

Write-Host ("Versao detectada: {0}" -f $matchedProfile.Name) -ForegroundColor Cyan
foreach ($p in $matchedProfile.Patches) {
    $rep = HexToBytes $p.Replace
    [Array]::Copy($rep, 0, $gaBytes, $p.PatchOff, $rep.Length)
}

# Patch level1: activate Language GameObject (pid=20) + adjust OptionsRoot_Grid (MB pid=6689)
$lvlBytes = [System.IO.File]::ReadAllBytes($bakLvl)

function ReadUInt32BE([byte[]]$b, [int]$o) {
    $tmp = $b[$o..($o+3)]; [Array]::Reverse($tmp); return [BitConverter]::ToUInt32($tmp, 0)
}
function ReadUInt64BE([byte[]]$b, [int]$o) {
    $tmp = $b[$o..($o+7)]; [Array]::Reverse($tmp); return [BitConverter]::ToUInt64($tmp, 0)
}

$metaSize   = [int](ReadUInt32BE $lvlBytes 20)
$dataOffset = [int](ReadUInt64BE $lvlBytes 32)
$pos = 48
while ($lvlBytes[$pos] -ne 0) { $pos++ }
$pos += 1 + 4 + 1
$tc = [BitConverter]::ToInt32($lvlBytes, $pos); $pos += 4
$types = New-Object int[] $tc
for ($t = 0; $t -lt $tc; $t++) {
    $cid = [BitConverter]::ToInt32($lvlBytes, $pos)
    $types[$t] = $cid
    $pos += 4 + 1 + 2 + $(if ($cid -eq 114) { 16 } else { 0 }) + 16
}
$oc = [BitConverter]::ToInt32($lvlBytes, $pos); $pos += 4
$relPos = $pos - 48
$relPos = ($relPos + 3) -band (-bnot 3)
$pos = 48 + $relPos

$patchedLang = $false
$patchedGrid = $false

for ($idx = 0; $idx -lt $oc; $idx++) {
    $eOff   = $pos + $idx * 24
    $pathId = [BitConverter]::ToInt64($lvlBytes, $eOff)
    $bstart = [int][BitConverter]::ToUInt64($lvlBytes, $eOff + 8)
    $bsz    = [int][BitConverter]::ToUInt32($lvlBytes, $eOff + 16)
    $tid    = [BitConverter]::ToInt32($lvlBytes, $eOff + 20)

    if ($pathId -eq 20 -and $types[$tid] -eq 1) {
        $objOff = $dataOffset + $bstart
        $cc     = [BitConverter]::ToUInt32($lvlBytes, $objOff)
        $npos   = $objOff + 4 + $cc * 12 + 4
        $nlen   = [BitConverter]::ToInt32($lvlBytes, $npos)
        $name   = [System.Text.Encoding]::UTF8.GetString($lvlBytes, $npos + 4, $nlen)
        if ($name -ne "Language") { throw "Objeto pid=20 inesperado em level1: $name" }
        $after  = $npos + 4 + (($nlen + 3) -band (-bnot 3))
        if ($lvlBytes[$after + 2] -ne 0) { throw "Language m_IsActive inesperado em level1" }
        $lvlBytes[$after + 2] = 1
        $patchedLang = $true
    }
    elseif ($pathId -eq 6689 -and $types[$tid] -eq 114) {
        $objOff  = $dataOffset + $bstart
        $padTop  = [BitConverter]::ToInt32($lvlBytes, $objOff + 40)
        $spaceY  = [BitConverter]::ToSingle($lvlBytes, $objOff + 72)
        if ($padTop -ne 75 -or [Math]::Abs($spaceY - 15.0) -gt 0.001) {
            throw "Parametros da grade inesperados em level1: padTop=$padTop spaceY=$spaceY"
        }
        $newPad = [BitConverter]::GetBytes([int]40)
        $newSpc = [BitConverter]::GetBytes([float]9.0)
        [Array]::Copy($newPad, 0, $lvlBytes, $objOff + 40, 4)
        [Array]::Copy($newSpc, 0, $lvlBytes, $objOff + 72, 4)
        $patchedGrid = $true
    }
}

if (-not $patchedLang -or -not $patchedGrid) {
    Write-Host "[ERRO] Nao foi possivel localizar os objetos esperados em level1. Nada foi alterado." -ForegroundColor Red
    exit 1
}

[System.IO.File]::WriteAllBytes($GaPath, $gaBytes)
[System.IO.File]::WriteAllBytes($LvlPath, $lvlBytes)

Write-Host ""
Write-Host "[OK] Seletor de idioma nativo ativado com sucesso!" -ForegroundColor Green
Write-Host "Abra o jogo -> Opcoes -> Idioma para alternar entre Automatico, Portugues (BR) e English."
Write-Host "Backup original salvo em: $BakDir"
