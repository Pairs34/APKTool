Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

$SCRIPT_DIR   = Split-Path -Parent $MyInvocation.MyCommand.Path
$TOOLS_DIR    = Join-Path $SCRIPT_DIR "tools"
$WORK_DIR     = Join-Path $SCRIPT_DIR "workspace"
$DEBUG_KS     = Join-Path $env:USERPROFILE ".android\debug.keystore"
foreach ($d in @($TOOLS_DIR,$WORK_DIR)) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d | Out-Null }
}
$APKTOOL_JAR  = Join-Path $TOOLS_DIR "apktool.jar"
$APKTOOL_BAT  = Join-Path $TOOLS_DIR "apktool.bat"
$UBER_SIGNER  = Join-Path $TOOLS_DIR "uber-apk-signer.jar"
$ZIPALIGN_EXE = Join-Path $TOOLS_DIR "zipalign.exe"
$AAPT2_EXE    = Join-Path $TOOLS_DIR "aapt2.exe"
$JAVA_CMD     = "java"

$BG    = [System.Drawing.Color]::FromArgb(18,18,28)
$SURF  = [System.Drawing.Color]::FromArgb(26,26,40)
$INPUT = [System.Drawing.Color]::FromArgb(34,34,52)
$SEP   = [System.Drawing.Color]::FromArgb(52,52,78)
$BLUE  = [System.Drawing.Color]::FromArgb(99,149,255)
$GREEN = [System.Drawing.Color]::FromArgb(56,210,136)
$RED   = [System.Drawing.Color]::FromArgb(248,81,81)
$YELL  = [System.Drawing.Color]::FromArgb(250,196,64)
$ORG   = [System.Drawing.Color]::FromArgb(251,121,37)
$PUR   = [System.Drawing.Color]::FromArgb(180,100,255)
$TEAL  = [System.Drawing.Color]::FromArgb(34,198,178)
$TXT   = [System.Drawing.Color]::FromArgb(220,220,236)
$SUB   = [System.Drawing.Color]::FromArgb(130,130,160)
$WHITE = [System.Drawing.Color]::White
$LOGBG = [System.Drawing.Color]::FromArgb(10,10,18)

$FN    = New-Object System.Drawing.Font("Segoe UI",9)
$FB    = New-Object System.Drawing.Font("Segoe UI",9,[System.Drawing.FontStyle]::Bold)
$FS    = New-Object System.Drawing.Font("Segoe UI",8)
$FT    = New-Object System.Drawing.Font("Segoe UI",13,[System.Drawing.FontStyle]::Bold)
$FLBL  = New-Object System.Drawing.Font("Segoe UI",7,[System.Drawing.FontStyle]::Bold)
$FBIG  = New-Object System.Drawing.Font("Segoe UI",10,[System.Drawing.FontStyle]::Bold)
$FMONO = New-Object System.Drawing.Font("Consolas",9)

$tip = New-Object System.Windows.Forms.ToolTip
$tip.AutoPopDelay=8000; $tip.InitialDelay=400

function Find-Java {
    $j=Get-Command java -ErrorAction SilentlyContinue
    if($j){return $j.Source}
    if($env:JAVA_HOME){return Join-Path $env:JAVA_HOME "bin\java.exe"}
    return $null
}
function Invoke-Tool([string]$Exe,[string]$Arg) {
    $psi=New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName=$Exe; $psi.Arguments=$Arg
    $psi.UseShellExecute=$false
    $psi.RedirectStandardOutput=$true; $psi.RedirectStandardError=$true
    $psi.CreateNoWindow=$true
    $proc=[System.Diagnostics.Process]::Start($psi)
    $o=$proc.StandardOutput.ReadToEnd(); $e=$proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    [PSCustomObject]@{ExitCode=$proc.ExitCode;Out=$o;Err=$e}
}
function Invoke-Apk([string]$Arg){ Invoke-Tool $JAVA_CMD "-jar `"$APKTOOL_JAR`" $Arg" }

function MakeBtn([string]$text,[int]$x,[int]$y,[int]$w,[int]$h,[System.Drawing.Color]$bg,[System.Drawing.Font]$f,[string]$tip2=""){
    $b=New-Object System.Windows.Forms.Button
    $b.Text=$text; $b.SetBounds($x,$y,$w,$h)
    $b.BackColor=$bg; $b.ForeColor=$WHITE
    $b.FlatStyle="Flat"; $b.FlatAppearance.BorderSize=0
    $b.Font=if($f){$f}else{$FB}
    $b.Cursor=[System.Windows.Forms.Cursors]::Hand
    $b.UseCompatibleTextRendering=$false
    if($tip2){$tip.SetToolTip($b,$tip2)}
    return $b
}

function MakeTxt([int]$x,[int]$y,[int]$w,[bool]$pwd=$false,[string]$tip2=""){
    $t=New-Object System.Windows.Forms.TextBox
    $t.SetBounds($x,$y,$w,28)
    $t.BackColor=$INPUT; $t.ForeColor=$TXT
    $t.BorderStyle="FixedSingle"; $t.Font=$FN
    if($pwd){$t.PasswordChar='*'}
    if($tip2){$tip.SetToolTip($t,$tip2)}
    return $t
}

function MakeLbl([string]$text,[int]$x,[int]$y,[int]$w,[System.Drawing.Color]$c,[System.Drawing.Font]$f){
    $l=New-Object System.Windows.Forms.Label
    $l.Text=$text; $l.SetBounds($x,$y,$w,18)
    $l.ForeColor=if($c){$c}else{$SUB}
    $l.Font=if($f){$f}else{$FLBL}
    $l.BackColor=[System.Drawing.Color]::Transparent
    $l.AutoSize=$false; $l.UseCompatibleTextRendering=$false
    return $l
}

function MakeSep([System.Windows.Forms.Control]$parent,[int]$x,[int]$y,[int]$w){
    $s=New-Object System.Windows.Forms.Label
    $s.SetBounds($x,$y,$w,1); $s.BackColor=$SEP
    $parent.Controls.Add($s)
}

function MakeSecHdr([System.Windows.Forms.Control]$parent,[string]$text,[int]$y,[System.Drawing.Color]$c){
    $dot=New-Object System.Windows.Forms.Label
    $dot.SetBounds(16,$y,4,14); $dot.BackColor=$c
    $parent.Controls.Add($dot)
    $l=New-Object System.Windows.Forms.Label
    $l.Text=$text.ToUpper()
    $l.SetBounds(26,$y,700,14)
    $l.Font=$FLBL; $l.ForeColor=$c
    $l.BackColor=[System.Drawing.Color]::Transparent
    $l.UseCompatibleTextRendering=$false
    $parent.Controls.Add($l)
    MakeSep $parent 16 ($y+16) 800
}

$CONTENT_W = 840

$form=New-Object System.Windows.Forms.Form
$form.Text="APK Toolkit Pro"
$form.ClientSize=New-Object System.Drawing.Size(880,720)
$form.StartPosition="CenterScreen"
$form.FormBorderStyle="Sizable"
$form.MinimumSize=New-Object System.Drawing.Size(880,720)
$form.BackColor=$BG

$pnlHdr=New-Object System.Windows.Forms.Panel
$pnlHdr.SetBounds(0,0,880,60); $pnlHdr.BackColor=$SURF
$pnlHdr.Anchor="Top,Left,Right"
$pnlHdr.Add_Paint({
    param($s,$e)
    $pen=New-Object System.Drawing.Pen($BLUE,2)
    $e.Graphics.DrawLine($pen,0,$s.Height-1,$s.Width,$s.Height-1)
    $pen.Dispose()
})
$form.Controls.Add($pnlHdr)

$lTitle=New-Object System.Windows.Forms.Label
$lTitle.Text="  APK Toolkit Pro"
$lTitle.SetBounds(4,8,360,34); $lTitle.Font=$FT
$lTitle.ForeColor=$WHITE; $lTitle.BackColor=[System.Drawing.Color]::Transparent
$lTitle.UseCompatibleTextRendering=$false
$pnlHdr.Controls.Add($lTitle)

$lSub=New-Object System.Windows.Forms.Label
$lSub.Text="apktool 3.0.2  ·  uber-apk-signer 1.3.0  ·  2026"
$lSub.SetBounds(8,40,420,14); $lSub.Font=$FS
$lSub.ForeColor=$SUB; $lSub.BackColor=[System.Drawing.Color]::Transparent
$lSub.UseCompatibleTextRendering=$false
$pnlHdr.Controls.Add($lSub)

$lJava=New-Object System.Windows.Forms.Label
$lJava.Text="Java: ..."
$lJava.SetBounds(480,20,380,20); $lJava.Font=$FS
$lJava.ForeColor=$SUB; $lJava.TextAlign="MiddleRight"
$lJava.BackColor=[System.Drawing.Color]::Transparent
$lJava.UseCompatibleTextRendering=$false
$pnlHdr.Controls.Add($lJava)

$TAB_H=34
$pnlTabBar=New-Object System.Windows.Forms.Panel
$pnlTabBar.SetBounds(0,60,880,$TAB_H); $pnlTabBar.BackColor=$SURF
$pnlTabBar.Anchor="Top,Left,Right"
$pnlTabBar.Add_Paint({
    param($s,$e)
    $pen=New-Object System.Drawing.Pen($SEP,1)
    $e.Graphics.DrawLine($pen,0,$s.Height-1,$s.Width,$s.Height-1)
    $pen.Dispose()
})
$form.Controls.Add($pnlTabBar)

$pnlContent=New-Object System.Windows.Forms.Panel
$pnlContent.SetBounds(0,94,880,600)
$pnlContent.BackColor=$BG
$pnlContent.Anchor="Top,Left,Right,Bottom"
$form.Controls.Add($pnlContent)

$TAB_NAMES=@("Ana Islemler","Imzalama","Arac Kurulum","Keystore?","Log")
$tabBtns=@(); $tabPages=@()
$TAB_BW=130; $TAB_BX=0
foreach($tn in $TAB_NAMES){
    $tb=New-Object System.Windows.Forms.Button
    $tb.Text=$tn; $tb.SetBounds($TAB_BX,0,$TAB_BW,$TAB_H)
    $tb.FlatStyle="Flat"; $tb.FlatAppearance.BorderSize=0
    $tb.BackColor=$SURF; $tb.ForeColor=$SUB
    $tb.Font=$FS; $tb.Cursor=[System.Windows.Forms.Cursors]::Hand
    $tb.UseCompatibleTextRendering=$false
    $pnlTabBar.Controls.Add($tb); $tabBtns+=$tb; $TAB_BX+=$TAB_BW

    $tp=New-Object System.Windows.Forms.Panel
    $tp.SetBounds(0,0,880,600); $tp.BackColor=$BG
    $tp.Dock="Fill"; $tp.Visible=$false
    $pnlContent.Controls.Add($tp); $tabPages+=$tp
}

$activeTab = -1
function Select-Tab([int]$idx){
    if($script:activeTab-ge0){
        $tabBtns[$script:activeTab].BackColor=$SURF
        $tabBtns[$script:activeTab].ForeColor=$SUB
        $tabPages[$script:activeTab].Visible=$false
    }
    $tabBtns[$idx].BackColor=$BG
    $tabBtns[$idx].ForeColor=$BLUE
    $tabPages[$idx].Visible=$true
    $script:activeTab=$idx
}
for($i=0;$i-lt$TAB_NAMES.Count;$i++){
    $ci=$i
    $tabBtns[$i].Add_Click({ Select-Tab $ci }.GetNewClosure())
}

$pgMain=$tabPages[0]; $pgSign=$tabPages[1]; $pgTools=$tabPages[2]
$pgInfo=$tabPages[3]; $pgLog=$tabPages[4]

$rtLog=New-Object System.Windows.Forms.RichTextBox
$rtLog.SetBounds(0,0,880,580); $rtLog.Dock="Fill"
$rtLog.ReadOnly=$true; $rtLog.BackColor=$LOGBG; $rtLog.ForeColor=$GREEN
$rtLog.Font=$FMONO; $rtLog.BorderStyle="None"; $rtLog.ScrollBars="Vertical"
$pgLog.Controls.Add($rtLog)

function Write-Log([string]$msg,[string]$clr="Green"){
    $m=@{Green=$GREEN;Red=$RED;Yellow=$YELL;Cyan=$BLUE;White=$TXT;Orange=$ORG;Purple=$PUR;Teal=$TEAL}
    $c=if($m[$clr]){$m[$clr]}else{$GREEN}
    $ts="[$((Get-Date).ToString('HH:mm:ss'))]  "
    $rtLog.SelectionStart=$rtLog.TextLength; $rtLog.SelectionLength=0
    $rtLog.SelectionColor=$SUB; $rtLog.AppendText($ts)
    $rtLog.SelectionColor=$c; $rtLog.AppendText("$msg`n")
    $rtLog.ScrollToCaret()
}
function GoLog { Select-Tab 4 }
function ChkJava { if(-not(Find-Java)){Write-Log "Java bulunamadi! JDK kurun." "Red";GoLog;return $false} $true }
function ChkApk  { if(-not(Test-Path $APKTOOL_JAR)){Write-Log "apktool.jar eksik. Arac Kurulum'dan indirin." "Red";GoLog;return $false} $true }

$MARGIN=20
$LH=18
$IH=28
$ROW=52

function Field([System.Windows.Forms.Control]$p,[string]$label,[int]$x,[int]$y,[int]$w,[bool]$pwd=$false,[string]$tip2=""){
    $lbl=MakeLbl $label $x $y ($w+58) $SUB $FLBL
    $p.Controls.Add($lbl)
    $t=MakeTxt $x ($y+$LH) $w $pwd $tip2
    $p.Controls.Add($t)
    return $t
}

# ══════════════════════════════════════════════════════════════════════
#  PAGE 0 — ANA ISLEMLER
# ══════════════════════════════════════════════════════════════════════
$y0=16

MakeSecHdr $pgMain "Dosya Secimi" $y0 $BLUE; $y0+=26

$txtApk=Field $pgMain "APK Dosyasi" $MARGIN ($y0) 740
$bPA=MakeBtn "···" ($MARGIN+746) ($y0+$LH) 52 28 $SEP $FB "APK sec"
$bPA.Add_Click({ $fd=New-Object System.Windows.Forms.OpenFileDialog; $fd.Filter="APK (*.apk)|*.apk|Tum (*.*)|*.*"; if($fd.ShowDialog()-eq"OK"){$txtApk.Text=$fd.FileName} })
$pgMain.Controls.Add($bPA); $y0+=$ROW

$txtFolder=Field $pgMain "Kaynak Klasor  (Build icin apktool d ciktisi)" $MARGIN $y0 740
$bPF=MakeBtn "···" ($MARGIN+746) ($y0+$LH) 52 28 $SEP $FB "Klasor sec"
$bPF.Add_Click({ $fbd=New-Object System.Windows.Forms.FolderBrowserDialog; if($fbd.ShowDialog()-eq"OK"){$txtFolder.Text=$fbd.SelectedPath} })
$pgMain.Controls.Add($bPF); $y0+=$ROW+8

MakeSep $pgMain $MARGIN $y0 840; $y0+=12
MakeSecHdr $pgMain "Cikti" $y0 $TEAL; $y0+=26

$txtOut=Field $pgMain "Cikti Dizini" $MARGIN $y0 740
$txtOut.Text=$WORK_DIR
$bPO=MakeBtn "···" ($MARGIN+746) ($y0+$LH) 52 28 $SEP $FB "Klasor sec"
$bPO.Add_Click({ $fbd=New-Object System.Windows.Forms.FolderBrowserDialog; if($fbd.ShowDialog()-eq"OK"){$txtOut.Text=$fbd.SelectedPath} })
$pgMain.Controls.Add($bPO); $y0+=$ROW+8

MakeSep $pgMain $MARGIN $y0 840; $y0+=12
MakeSecHdr $pgMain "Secenekler" $y0 $PUR; $y0+=26

function MChk([System.Windows.Forms.Control]$p,[string]$t,[int]$x,[int]$y,[string]$tip2=""){
    $c=New-Object System.Windows.Forms.CheckBox
    $c.Text=$t; $c.SetBounds($x,$y,230,22)
    $c.ForeColor=$TXT; $c.Font=$FN; $c.BackColor=[System.Drawing.Color]::Transparent
    $c.FlatStyle="Flat"; $c.UseCompatibleTextRendering=$false
    if($tip2){$tip.SetToolTip($c,$tip2)}
    $p.Controls.Add($c); return $c
}
$chkDebug=MChk $pgMain "--debuggable (test modu)" $MARGIN $y0 "android:debuggable=true ekler"
$chkForce=MChk $pgMain "Zorla yaz (-f)" ($MARGIN+240) $y0 "Mevcut ciktinin uzerine yazar"
$chkNoRes=MChk $pgMain "Smali atla (-r)" ($MARGIN+460) $y0 "Sadece kaynak degisikligi icin hizlandirir"
$y0+=34

MakeSep $pgMain $MARGIN $y0 840; $y0+=12
MakeSecHdr $pgMain "Islemler" $y0 $PUR; $y0+=26

$BW3=254; $BH=52; $BG3=12
$btnDecompile=MakeBtn "DECOMPILE"  ($MARGIN)                $y0 $BW3 $BH ([System.Drawing.Color]::FromArgb(37,99,235))  $FBIG "APK → smali + XML"
$btnBuild    =MakeBtn "BUILD"      ($MARGIN+$BW3+$BG3)      $y0 $BW3 $BH ([System.Drawing.Color]::FromArgb(5,148,103))  $FBIG "Klasor → APK"
$btnZipAlign =MakeBtn "ZIPALIGN"   ($MARGIN+$BW3*2+$BG3*2)  $y0 ($CONTENT_W-$MARGIN-$BW3*2-$BG3*2-$MARGIN) $BH ([System.Drawing.Color]::FromArgb(172,83,9)) $FBIG "4-byte hizalama"
foreach($b in @($btnDecompile,$btnBuild,$btnZipAlign)){$pgMain.Controls.Add($b)}
$y0+=$BH+10

$btnPipeline=MakeBtn "TAM PIPELINE  —  Build  ›  ZipAlign  ›  Sign" $MARGIN $y0 ($CONTENT_W-$MARGIN*2) 52 $PUR $FBIG "Tek tikla: derle + hizala + imzala"
$pgMain.Controls.Add($btnPipeline)

$btnDecompile.Add_Click({
    if(!(ChkJava)-or!(ChkApk)){return}
    $apk=$txtApk.Text.Trim()
    if(-not $apk-or-not(Test-Path $apk)){Write-Log "Gecerli APK seciniz." "Red";GoLog;return}
    $n=[System.IO.Path]::GetFileNameWithoutExtension($apk)
    $od=Join-Path $txtOut.Text "${n}_decompiled"
    $fl=""; if($chkForce.Checked){$fl+=" -f"}; if($chkNoRes.Checked){$fl+=" -r"}
    Write-Log "DECOMPILE  $apk" "Cyan"
    $r=Invoke-Apk "d `"$apk`" -o `"$od`"$fl"
    if($r.ExitCode-eq0){Write-Log "OK: $od" "Green";$txtFolder.Text=$od}
    else{Write-Log "HATA: $($r.Err)" "Red"}
    GoLog
})
$btnBuild.Add_Click({
    if(!(ChkJava)-or!(ChkApk)){return}
    $fld=$txtFolder.Text.Trim()
    if(-not $fld-or-not(Test-Path $fld)){Write-Log "Kaynak klasor seciniz." "Red";GoLog;return}
    $oa=Join-Path $txtOut.Text "$((Split-Path $fld -Leaf))_unsigned.apk"
    $fl=if($chkDebug.Checked){" --debuggable"}else{""}
    Write-Log "BUILD  $fld" "Cyan"
    $r=Invoke-Apk "b `"$fld`"$fl -o `"$oa`""
    if($r.ExitCode-eq0){Write-Log "OK: $oa" "Green";$txtApk.Text=$oa}
    else{Write-Log "HATA: $($r.Err)" "Red"}
    GoLog
})
$btnZipAlign.Add_Click({
    if(-not(Test-Path $ZIPALIGN_EXE)){Write-Log "zipalign.exe eksik." "Red";GoLog;return}
    $apk=$txtApk.Text.Trim()
    if(-not $apk-or-not(Test-Path $apk)){Write-Log "APK seciniz." "Red";GoLog;return}
    $oa=Join-Path $txtOut.Text "$([System.IO.Path]::GetFileNameWithoutExtension($apk))_aligned.apk"
    Write-Log "ZIPALIGN  $apk" "Cyan"
    $r=Invoke-Tool $ZIPALIGN_EXE "-f -v 4 `"$apk`" `"$oa`""
    if($r.ExitCode-eq0){Write-Log "OK: $oa" "Green";$txtApk.Text=$oa}
    else{Write-Log "HATA: $($r.Err)" "Red"}
    GoLog
})
$btnPipeline.Add_Click({
    if(!(ChkJava)-or!(ChkApk)){return}
    $fld=$txtFolder.Text.Trim()
    if(-not $fld-or-not(Test-Path $fld)){Write-Log "Kaynak klasor seciniz." "Red";GoLog;return}
    $n=(Split-Path $fld -Leaf)
    $un=Join-Path $txtOut.Text "${n}_unsigned.apk"
    $al=Join-Path $txtOut.Text "${n}_aligned.apk"
    $sg=Join-Path $txtOut.Text "${n}_signed.apk"
    Write-Log "═══ TAM PIPELINE ═══" "Purple"
    $fl=if($chkDebug.Checked){" --debuggable"}else{""}
    Write-Log "  1/3 BUILD..." "Cyan"
    $r=Invoke-Apk "b `"$fld`"$fl -o `"$un`""
    if($r.ExitCode-ne0){Write-Log "BUILD HATASI: $($r.Err)" "Red";GoLog;return}
    Write-Log "  OK: $un" "Green"
    if(Test-Path $ZIPALIGN_EXE){
        Write-Log "  2/3 ZIPALIGN..." "Cyan"
        $r=Invoke-Tool $ZIPALIGN_EXE "-f -v 4 `"$un`" `"$al`""
        if($r.ExitCode-ne0){Write-Log "ZIPALIGN HATASI: $($r.Err)" "Red";GoLog;return}
        Write-Log "  OK: $al" "Green"; $ts=$al
    } else { Write-Log "  ZipAlign yok, atlandi." "Yellow"; $ts=$un }
    $ks=$txtKs.Text.Trim(); $kp=$txtKsP.Text.Trim()
    $al2=$txtAlias.Text.Trim(); $ap=$txtAliasP.Text.Trim()
    if((Test-Path $UBER_SIGNER)-and $ks-and $kp){
        Write-Log "  3/3 SIGN..." "Cyan"
        $r=Invoke-Tool $JAVA_CMD "-jar `"$UBER_SIGNER`" --apks `"$ts`" --ks `"$ks`" --ksPass `"$kp`" --ksAlias `"$al2`" --ksAliasPass `"$ap`" --out `"$sg`""
        if($r.ExitCode-eq0){Write-Log "  OK: $sg" "Green";$txtApk.Text=$sg}
        else{Write-Log "  SIGN HATASI: $($r.Err)" "Red"}
    } else { Write-Log "  Imzalama atlandi. Imzalama sekmesini doldurun." "Yellow" }
    Write-Log "═══ TAMAMLANDI ═══" "Purple"
    GoLog
})

# ══════════════════════════════════════════════════════════════════════
#  PAGE 1 — IMZALAMA
# ══════════════════════════════════════════════════════════════════════
$y1=16

$lBnr=New-Object System.Windows.Forms.Label
$lBnr.Text="  Her APK imzalanmak zorundadir. DEBUG keystore sadece test icindedir, Play Store kabul etmez."
$lBnr.SetBounds(0,$y1,880,28)
$lBnr.BackColor=([System.Drawing.Color]::FromArgb(60,48,6))
$lBnr.ForeColor=$YELL; $lBnr.Font=$FS
$lBnr.TextAlign="MiddleLeft"; $lBnr.UseCompatibleTextRendering=$false
$pgSign.Controls.Add($lBnr); $y1+=38

MakeSecHdr $pgSign "Mevcut Keystore ile Imzala" $y1 $BLUE; $y1+=26

$txtKs=Field $pgSign "Keystore Dosyasi  (.jks / .keystore)" $MARGIN $y1 738
$bPKs=MakeBtn "···" ($MARGIN+744) ($y1+$LH) 52 28 $SEP $FB
$bPKs.Add_Click({ $fd=New-Object System.Windows.Forms.OpenFileDialog; $fd.Filter="Keystore (*.keystore;*.jks)|*.keystore;*.jks|Tum (*.*)|*.*"; if($fd.ShowDialog()-eq"OK"){$txtKs.Text=$fd.FileName} })
$pgSign.Controls.Add($bPKs); $y1+=$ROW

$C3W=240
$txtKsP  =Field $pgSign "Store Sifresi"  $MARGIN         $y1 $C3W $true
$txtAlias=Field $pgSign "Alias"          ($MARGIN+$C3W+12) $y1 $C3W
$txtAliasP=Field $pgSign "Alias Sifresi" ($MARGIN+$C3W*2+24) $y1 $C3W $true
$y1+=$ROW+4

$btnDbgKs=MakeBtn "DEBUG KS KULLAN" $MARGIN $y1 200 32 ([System.Drawing.Color]::FromArgb(45,72,45)) $FB "~/.android/debug.keystore | sifre: android"
$btnDbgKs.Add_Click({
    if(Test-Path $DEBUG_KS){
        $txtKs.Text=$DEBUG_KS; $txtKsP.Text="android"
        $txtAlias.Text="androiddebugkey"; $txtAliasP.Text="android"
        Write-Log "Debug KS yuklendi. SADECE TEST!" "Yellow"
    } else { Write-Log "Debug KS bulunamadi: $DEBUG_KS" "Red" }
})
$pgSign.Controls.Add($btnDbgKs)

$btnSignNow=MakeBtn "IMZALA  (Ana sekmedeki APK)" ($MARGIN+212) $y1 ($CONTENT_W-$MARGIN-212-$MARGIN) 32 $GREEN $FB "txtApk'daki dosyayi imzalar"
$btnSignNow.ForeColor=([System.Drawing.Color]::FromArgb(10,10,20))
$btnSignNow.Add_Click({
    $apk=$txtApk.Text.Trim(); $ks=$txtKs.Text.Trim()
    $kp=$txtKsP.Text.Trim(); $al=$txtAlias.Text.Trim(); $ap=$txtAliasP.Text.Trim()
    if(-not(Test-Path $apk)){Write-Log "Ana sekmeden APK seciniz." "Red";GoLog;return}
    if(-not(Test-Path $ks)) {Write-Log "Keystore seciniz." "Red";GoLog;return}
    if(-not(Test-Path $UBER_SIGNER)){Write-Log "uber-apk-signer.jar eksik." "Red";GoLog;return}
    $sg=Join-Path $txtOut.Text "$([System.IO.Path]::GetFileNameWithoutExtension($apk))_signed.apk"
    Write-Log "IMZALAMA: $apk" "Cyan"
    $r=Invoke-Tool $JAVA_CMD "-jar `"$UBER_SIGNER`" --apks `"$apk`" --ks `"$ks`" --ksPass `"$kp`" --ksAlias `"$al`" --ksAliasPass `"$ap`" --out `"$sg`""
    if($r.ExitCode-eq0){Write-Log "Imzalandi: $sg" "Green";$txtApk.Text=$sg}
    else{Write-Log "HATA: $($r.Err)" "Red"}
    GoLog
})
$pgSign.Controls.Add($btnSignNow); $y1+=44

MakeSep $pgSign $MARGIN $y1 840; $y1+=12
MakeSecHdr $pgSign "Yeni Keystore Olustur  (Production)" $y1 $ORG; $y1+=26

$NK1=196
$txtNAlias=Field $pgSign "Alias"           $MARGIN       $y1 $NK1
$txtNPass =Field $pgSign "Sifre (min 6)"  ($MARGIN+$NK1+10) $y1 $NK1 $true
$txtNCN   =Field $pgSign "Ad Soyad (CN)"  ($MARGIN+$NK1*2+20) $y1 $NK1
$txtNOrg  =Field $pgSign "Organizasyon"   ($MARGIN+$NK1*3+30) $y1 ($CONTENT_W-$MARGIN-$NK1*3-30-$MARGIN)
$txtNAlias.Text="mykey"; $txtNCN.Text="My App"; $txtNOrg.Text="MyOrg"
$y1+=$ROW

$txtNCC =Field $pgSign "Ulke Kodu" $MARGIN $y1 80
$txtNVal=Field $pgSign "Gecerlilik (gun)" ($MARGIN+92) $y1 130
$txtNCC.Text="TR"; $txtNVal.Text="10000"

$btnCrtKs=MakeBtn "KEYSTORE OLUSTUR" ($MARGIN+240) ($y1+$LH) ($CONTENT_W-$MARGIN-240-$MARGIN) 30 $ORG $FBIG "workspace/my_keystore.jks olusturur"
$btnCrtKs.Add_Click({
    $al=$txtNAlias.Text.Trim(); $pw=$txtNPass.Text.Trim()
    $cn=$txtNCN.Text.Trim(); $og=$txtNOrg.Text.Trim()
    $cc=$txtNCC.Text.Trim(); $vl=$txtNVal.Text.Trim()
    if($pw.Length-lt6){Write-Log "Sifre min 6 karakter!" "Red";GoLog;return}
    if(-not $al){Write-Log "Alias bos olamaz!" "Red";GoLog;return}
    $ksf=Join-Path $WORK_DIR "my_keystore.jks"
    $kt="keytool"
    if($env:JAVA_HOME-and(Test-Path(Join-Path $env:JAVA_HOME "bin\keytool.exe"))){$kt=Join-Path $env:JAVA_HOME "bin\keytool.exe"}
    $dn="CN=$cn, OU=Dev, O=$og, L=Istanbul, ST=Istanbul, C=$cc"
    $ka="-genkeypair -keystore `"$ksf`" -alias `"$al`" -keyalg RSA -keysize 2048 -validity $vl -storepass `"$pw`" -keypass `"$pw`" -dname `"$dn`" -noprompt"
    Write-Log "Keystore olusturuluyor: $ksf" "Cyan"
    $r=Invoke-Tool $kt $ka
    if($r.ExitCode-eq0){
        Write-Log "Olusturuldu: $ksf" "Green"
        $txtKs.Text=$ksf; $txtKsP.Text=$pw; $txtAlias.Text=$al; $txtAliasP.Text=$pw
        Write-Log "Imzalama alanlari dolduruldu." "White"
    } else { Write-Log "HATA: $($r.Out)`n$($r.Err)" "Red" }
    GoLog
})
$pgSign.Controls.Add($btnCrtKs)

# ══════════════════════════════════════════════════════════════════════
#  PAGE 2 — ARAC KURULUM
# ══════════════════════════════════════════════════════════════════════
$toolList=@(
    [PSCustomObject]@{Name="apktool.jar  (v3.0.2)";     Desc="APK decompile + build";    Url="https://github.com/iBotPeaches/Apktool/releases/download/v3.0.2/apktool_3.0.2.jar";                              File=$APKTOOL_JAR},
    [PSCustomObject]@{Name="uber-apk-signer  (v1.3.0)"; Desc="V1/V2/V3 imzalama";       Url="https://github.com/patrickfav/uber-apk-signer/releases/download/v1.3.0/uber-apk-signer-1.3.0.jar";              File=$UBER_SIGNER},
    [PSCustomObject]@{Name="apktool.bat";                Desc="Windows CMD wrapper";      Url="https://raw.githubusercontent.com/iBotPeaches/Apktool/master/scripts/windows/apktool.bat";                      File=$APKTOOL_BAT}
)

$ty2=16
foreach($tool in $toolList){
    $t=$tool
    $okC=if(Test-Path $t.File){$GREEN}else{$RED}
    $okT=if(Test-Path $t.File){"● KURULU"}else{"○ EKSIK"}

    $lN=New-Object System.Windows.Forms.Label; $lN.Text=$t.Name
    $lN.SetBounds($MARGIN,($ty2+4),340,20); $lN.Font=$FB; $lN.ForeColor=$TXT
    $lN.BackColor=[System.Drawing.Color]::Transparent; $lN.UseCompatibleTextRendering=$false
    $pgTools.Controls.Add($lN)

    $lD=New-Object System.Windows.Forms.Label; $lD.Text=$t.Desc
    $lD.SetBounds($MARGIN,($ty2+24),340,16); $lD.Font=$FS; $lD.ForeColor=$SUB
    $lD.BackColor=[System.Drawing.Color]::Transparent; $lD.UseCompatibleTextRendering=$false
    $pgTools.Controls.Add($lD)

    $lSt=New-Object System.Windows.Forms.Label; $lSt.Text=$okT
    $lSt.SetBounds(480,($ty2+10),120,18); $lSt.Font=$FB; $lSt.ForeColor=$okC
    $lSt.BackColor=[System.Drawing.Color]::Transparent; $lSt.UseCompatibleTextRendering=$false
    $pgTools.Controls.Add($lSt)

    if(Test-Path $t.File){
        $sz="{0:N0} KB"-f((Get-Item $t.File).Length/1024)
        $lSz=New-Object System.Windows.Forms.Label; $lSz.Text=$sz
        $lSz.SetBounds(380,($ty2+10),96,18); $lSz.Font=$FS; $lSz.ForeColor=$SUB
        $lSz.TextAlign="MiddleRight"; $lSz.BackColor=[System.Drawing.Color]::Transparent
        $lSz.UseCompatibleTextRendering=$false; $pgTools.Controls.Add($lSz)
    }

    $bDl=MakeBtn "Indir" 614 ($ty2+6) 120 32 $BLUE $FB $t.Url
    $bDl.Tag=[PSCustomObject]@{Url=$t.Url;File=$t.File;St=$lSt}
    $bDl.Add_Click({
        $d=$this.Tag
        Write-Log "Indiriliyor: $($d.Url)" "Cyan"; GoLog
        $form.Enabled=$false
        try{
            $wc=New-Object System.Net.WebClient
            $wc.Headers.Add("User-Agent","APKToolkitPro/2026")
            $wc.DownloadFile($d.Url,$d.File)
            Write-Log "Indirildi: $([System.IO.Path]::GetFileName($d.File))" "Green"
            $d.St.Text="● KURULU"; $d.St.ForeColor=$GREEN
        } catch { Write-Log "INDIRME HATASI: $($_.Exception.Message)" "Red" }
        finally { $form.Enabled=$true }
    })
    $pgTools.Controls.Add($bDl)
    MakeSep $pgTools $MARGIN ($ty2+50) 840
    $ty2+=58
}

MakeSecHdr $pgTools "ZipAlign + AAPT2  (Android SDK'dan kopyala)" ($ty2+8) $YELL; $ty2+=34

$lSdkN=New-Object System.Windows.Forms.Label
$lSdkN.Text="Google lisansi nedeniyle dogrudan indirilemez. Yerel Android SDK Build-Tools klasorunuzden kopyalanir."
$lSdkN.SetBounds($MARGIN,($ty2+4),820,18); $lSdkN.Font=$FS; $lSdkN.ForeColor=$YELL
$lSdkN.BackColor=[System.Drawing.Color]::Transparent; $lSdkN.UseCompatibleTextRendering=$false
$pgTools.Controls.Add($lSdkN); $ty2+=26

$txtSdk=Field $pgTools "SDK Build-Tools Yolu" $MARGIN $ty2 738
$sdkBase=Join-Path $env:LOCALAPPDATA "Android\Sdk\build-tools"
if(Test-Path $sdkBase){
    $lat=Get-ChildItem $sdkBase -EA SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    if($lat){$txtSdk.Text=$lat.FullName}
}
$bPSdk=MakeBtn "···" ($MARGIN+744) ($ty2+$LH) 52 28 $SEP $FB
$bPSdk.Add_Click({ $fbd=New-Object System.Windows.Forms.FolderBrowserDialog; if($fbd.ShowDialog()-eq"OK"){$txtSdk.Text=$fbd.SelectedPath} })
$pgTools.Controls.Add($bPSdk); $ty2+=$ROW+8

$bCp=MakeBtn "Kopyala  (zipalign + aapt2)" $MARGIN $ty2 300 34 ([System.Drawing.Color]::FromArgb(120,70,0)) $FB
$bCp.Add_Click({
    $src=$txtSdk.Text.Trim()
    if(-not(Test-Path $src)){Write-Log "Gecerli yol girin." "Red";GoLog;return}
    $n=0; foreach($b2 in @("zipalign.exe","aapt2.exe")){
        $sf=Join-Path $src $b2; $df=Join-Path $TOOLS_DIR $b2
        if(Test-Path $sf){Copy-Item $sf $df -Force;Write-Log "Kopyalandi: $b2" "Green";$n++}
        else{Write-Log "$b2 bulunamadi: $sf" "Yellow"}
    }
    Write-Log "$n dosya kopyalandi." (if($n-gt0){"Green"}else{"Red"}); GoLog
})
$pgTools.Controls.Add($bCp)

$bChk=MakeBtn "Tum Araclari Kontrol Et" ($MARGIN+316) $ty2 ($CONTENT_W-$MARGIN-316-$MARGIN) 34 ([System.Drawing.Color]::FromArgb(0,70,110)) $FB
$bChk.Add_Click({
    Write-Log "══ ARAC KONTROLU ══" "Yellow"
    @(@{N="apktool.jar";P=$APKTOOL_JAR},@{N="uber-apk-signer.jar";P=$UBER_SIGNER},
      @{N="zipalign.exe";P=$ZIPALIGN_EXE},@{N="aapt2.exe";P=$AAPT2_EXE},@{N="apktool.bat";P=$APKTOOL_BAT}
    ) | ForEach-Object {
        if(Test-Path $_.P){$sz="{0:N0} KB"-f((Get-Item $_.P).Length/1024);Write-Log("  {0,-26} MEVCUT ({1})"-f$_.N,$sz)"Green"}
        else{Write-Log("  {0,-26} EKSIK"-f$_.N)"Red"}
    }
    $j=Find-Java; if($j){Write-Log "  Java: $j" "Green"}else{Write-Log "  Java: YOK!" "Red"}
    if(Test-Path $DEBUG_KS){Write-Log "  Debug KS: MEVCUT" "Green"}else{Write-Log "  Debug KS: YOK" "Yellow"}
    GoLog
})
$pgTools.Controls.Add($bChk)

# ══════════════════════════════════════════════════════════════════════
#  PAGE 3 — KEYSTORE NEDIR?
# ══════════════════════════════════════════════════════════════════════
$rtInfo=New-Object System.Windows.Forms.RichTextBox
$rtInfo.Dock="Fill"; $rtInfo.ReadOnly=$true
$rtInfo.BackColor=$LOGBG; $rtInfo.ForeColor=$TXT
$rtInfo.Font=$FMONO; $rtInfo.BorderStyle="None"
$rtInfo.Text=@"
KEYSTORE NEDiR VE NEDEN GEREKLiDiR?
══════════════════════════════════════════════════════

Android'de her APK imzalanmak ZORUNDADIR.
Imzasiz APK ne cihaza yuklenebilir ne de Play Store'a gonderilebilir.

KEYSTORE DOSYASI (.jks / .keystore)
  Ozel anahtarinizi ve sertifikanizi saklayan sifre korumal dosya.
  KAYBETMEYIN — kaybederseniz ayni uygulamayi guncelleyemezsiniz.

IMZA SEMALARI
  V1  JAR Signature    Android 6 ve oncesi
  V2  APK Signature    Android 7+, blok bazli
  V3  APK Signature    Android 9+, key rotation
  uber-apk-signer V1+V2+V3 imzayi ayni anda uygular.

DEBUG KEYSTORE  (~/.android/debug.keystore)
  Sifre: android  |  Alias: androiddebugkey
  SADECE TEST icin — Play Store KABUL ETMEZ.

RELEASE KEYSTORE
  Imzalama sekmesinden olusturun.
  Guvenli yerde saklayin, yedek alin.

IS AKISI
  1. Arac Kurulum  -> araclari indirin / kopyalayin
  2. Imzalama      -> release keystore olusturun
  3. Ana Islemler  -> APK sec + TAM PIPELINE

ARACLAR
  apktool.jar         APK <-> smali/XML  (Java 11+)
  uber-apk-signer     V1/V2/V3 imzalama + dahili zipalign
  zipalign.exe        4-byte hizalama (Play Store zorunlu)
  aapt2.exe           Android kaynak derleme
"@
$pgInfo.Controls.Add($rtInfo)

# ── STATUS BAR ─────────────────────────────────────────────────────────
$sb=New-Object System.Windows.Forms.StatusStrip; $sb.BackColor=$SURF
$sbl=New-Object System.Windows.Forms.ToolStripStatusLabel
$sbl.ForeColor=$SUB; $sbl.Text="Hazir  |  Tools: $TOOLS_DIR  |  Workspace: $WORK_DIR"
$sb.Items.Add($sbl)|Out-Null; $form.Controls.Add($sb)

# ── STARTUP ────────────────────────────────────────────────────────────
$form.Add_Shown({
    $j=Find-Java
    if($j){
        $r=Invoke-Tool $j "-version"
        $v=if($r.Err){$r.Err.Split("`n")[0].Trim()}else{$r.Out.Split("`n")[0].Trim()}
        $lJava.Text="Java: $v"; $lJava.ForeColor=$GREEN
    } else { $lJava.Text="Java: BULUNAMADI!"; $lJava.ForeColor=$RED }
    Write-Log "APK Toolkit Pro v2026 baslatildi." "Cyan"
    Write-Log "Tools    : $TOOLS_DIR" "White"
    Write-Log "Workspace: $WORK_DIR" "White"
    if(Test-Path $DEBUG_KS){Write-Log "Debug KS : $DEBUG_KS" "Teal"}
    Select-Tab 0
})

[void]$form.ShowDialog()
