#!/bin/sh
# Red Alert on Vanilla Conquer, the App Installer's app. Its first start brings the game's files into the engine's own
# folder, HOME/.config/vanilla-conquer/vanillara, where its settings and the saves are too (an uninstall keeps them):
# from the CDs EA gave away in 2008, as EA's RARs or their ISO images in HOME, or downloaded here once the player takes
# EA's licence; or from the demo's zip. Log: HOME/logs/redalert.log.
app=$(pwd)
data=$HOME/.config/vanilla-conquer/vanillara
dl=$data/download
log=$HOME/logs/redalert.log
font=$app/fonts/PixelifySans.ttf
mkdir -p "$data" "$HOME/logs"

# EA's freeware CDs, from EA's own server as the Internet Archive keeps it
EA=http://na.llnet.cnc3tv.ea.com/u/f/eagames/cnc3/cnc3tv/RedAlert
URL_allied=https://web.archive.org/web/20100130215623id_/$EA/RedAlert1_AlliedDisc.rar
URL_soviet=https://web.archive.org/web/20100130220258id_/$EA/RedAlert1_SovietDisc.rar
SIZE_allied=524014608
MD5_allied=0a528b4d12d01b9076c16687ebf821b0
SIZE_soviet=526433084
MD5_soviet=0035bad1775dfe3a7cf4de807b41a135
# the download is offered once both CDs' size and md5 are known
can_download() { [ -n "$MD5_allied" ] && [ -n "$MD5_soviet" ] && [ -n "$SIZE_allied" ] && [ -n "$SIZE_soviet" ]; }

# the Portuguese is here, not in goodluckOS's pt-BR.lang, so that the app brings its messages' translation
LANGUAGE=$(sed -n 's/^language=//p' "$HOME/.config/puppy/settings" 2>/dev/null | tail -n 1)
translate() {
    [ "$LANGUAGE" = pt-BR ] || return 0
    awk -v key="$1" 'index($0, key " = ") == 1 { print substr($0, length(key) + 4); exit }' <<'LANG'
Getting the game ready = Preparando o jogo
Looking for Red Alert in HOME = Procurando o Red Alert na HOME
No Red Alert in HOME. Copy EA's CDs (RedAlert1_AlliedDisc.rar and RedAlert1_SovietDisc.rar, or their ISO images) or the demo (ra95demo.zip) to HOME and open Red Alert again = Nenhum Red Alert na HOME. Copie os CDs da EA (RedAlert1_AlliedDisc.rar e RedAlert1_SovietDisc.rar, ou as imagens ISO deles) ou a demo (ra95demo.zip) para a HOME e abra o Red Alert de novo
Not enough room in HOME: %s MB free, %s MB needed = Falta espaço na HOME: %s MB livres, %s MB necessários
Copying the Allied CD = Copiando o CD dos Aliados
Copying the Soviet CD = Copiando o CD dos Soviéticos
Copying the demo = Copiando a demo
The game could not be copied: is %s whole? = Não deu para copiar o jogo: %s está inteiro?
%s isn't needed any more and can be deleted = %s não é mais necessário e pode ser apagado
Ready: starting the game = Pronto: abrindo o jogo
Press any button to go back = Aperte qualquer botão para voltar
EA gave Red Alert away in 2008. Its licence lets you install and play your own copy, but not share it, so this app comes without the game. It can download your own copy of EA's two CDs (about 1 GB), from EA's release as the Internet Archive keeps it. = A EA liberou o Red Alert de graça em 2008. A licença dela deixa você instalar e jogar a sua cópia, mas não compartilhar, então este app vem sem o jogo. Ele pode baixar a sua cópia dos dois CDs da EA (cerca de 1 GB), do lançamento da EA como o Internet Archive guarda.
The console needs the internet over the USB cable (network mode, with a phone or a computer sharing its connection). Downloading the CDs means you take EA's licence. = O console precisa de internet pelo cabo USB (modo rede, com um celular ou computador compartilhando a conexão). Baixar os CDs quer dizer que você aceita a licença da EA.
Cancel|Read the licence|Download = Cancelar|Ler a licença|Baixar
Left and right choose, A takes it = Esquerda e direita escolhem, A confirma
EA's licence for Red Alert = A licença da EA para o Red Alert
Up and down scroll, A or B go back = Cima e baixo rolam, A ou B voltam
The download of EA's CDs didn't finish. Download what is missing now? = O download dos CDs da EA não terminou. Baixar o que falta agora?
Later|Download = Depois|Baixar
Downloading the Allied CD (%s MB) = Baixando o CD dos Aliados (%s MB)
Downloading the Soviet CD (%s MB) = Baixando o CD dos Soviéticos (%s MB)
Checking the download = Conferindo o download
Couldn't download the CD: is the console on the internet? It goes on from where it stopped next time = Não deu para baixar o CD: o console está na internet? Na próxima vez ele continua de onde parou
The file downloaded isn't EA's CD, so it was deleted = O arquivo baixado não é o CD da EA, então foi apagado
LANG
}

# say <kind> "English text with %s" [args]: a line for the setup screen, translated as Puppy is
say() {
    _kind=$1
    _fmt=$(translate "$2")
    [ -n "$_fmt" ] || _fmt=$2
    shift 2
    printf '%s %s\n' "$_kind" "$(printf "$_fmt" "$@")"
}

fail() {
    say E "$@"
    say W "Press any button to go back"
    exit 1
}

# the CDs in HOME, a line each: allied|soviet <file>, EA's RARs or ISO images, by their volume labels; HOME's top only
# unless deep
find_cds() {
    depth=4
    [ "$1" = deep ] || depth=1
    find "$HOME" -maxdepth $depth \( -path "$HOME/.*" -o -path "$HOME/apps" \) -prune -o -type f \
            \( -name '*.[iI][sS][oO]' -o -name '*[rR][eE][dD][aA][lL][eE][rR][tT]*.[rR][aA][rR]' \) -print 2>/dev/null |
    while IFS= read -r f; do
        case $("$app/cdextract" "$f" 2>/dev/null) in
            CD1) echo "allied $f" ;;
            CD2) echo "soviet $f" ;;
        esac
    done
}

find_demo() {
    find "$HOME" -maxdepth 4 \( -path "$HOME/.*" -o -path "$HOME/apps" \) -prune -o -type f \
        -name '*[rR][aA]95[dD][eE][mM][oO]*.[zZ][iI][pP]' -print 2>/dev/null | head -n 1
}

room() {
    free=$(df -Pk "$HOME" | awk 'NR == 2 { print int($4 / 1024) }')
    [ "$free" -ge "$1" ] || fail "Not enough room in HOME: %s MB free, %s MB needed" "$free" "$1"
}

# cdextract's percentages as the setup screen's progress
progress() { awk '{ print "P " $1 " 100"; fflush() }'; }

# a file's size in bytes, 0 when it isn't there (busybox has no stat)
size_of() { ls -ln "$1" 2>/dev/null | awk '{ s = $5 } END { print s + 0 }'; }

has_cd() { [ -f "$data/$1/MAIN.MIX" ]; }
ready() { [ -f "$data/REDALERT.MIX" ] && { has_cd allied || has_cd soviet || [ -f "$data/MAIN.MIX" ]; }; }

# one CD, an ISO or EA's RAR: its REDALERT.MIX (the same on both) and its MAIN.MIX in allied/ or soviet/; the demo's
# files go
copy_cd() {
    room 560
    if [ "$1" = allied ]; then say S "Copying the Allied CD"; else say S "Copying the Soviet CD"; fi
    mkdir -p "$data/$1"
    "$app/cdextract" "$2" INSTALL/REDALERT.MIX "$data/REDALERT.MIX.part" MAIN.MIX "$data/$1/MAIN.MIX.part" | progress
    [ -f "$data/$1/MAIN.MIX.part" ] && [ -f "$data/REDALERT.MIX.part" ] ||
        fail "The game could not be copied: is %s whole?" "$(basename "$2")"
    mv "$data/REDALERT.MIX.part" "$data/REDALERT.MIX"
    mv "$data/$1/MAIN.MIX.part" "$data/$1/MAIN.MIX"
    rm -f "$data/MAIN.MIX"
}

# one CD's RAR from EA's release into $dl, on from where an earlier download stopped, then checked
download_cd() {
    eval "url=\$URL_$1 size=\$SIZE_$1 md5=\$MD5_$1"
    rar=$dl/$(basename "$url")
    mkdir -p "$dl"
    [ -f "$rar" ] && return 0
    have=$(size_of "$rar.part")
    room $(((size - have) / 1048576 + 560))
    if [ "$1" = allied ]; then say S "Downloading the Allied CD (%s MB)" $((size / 1048576))
    else say S "Downloading the Soviet CD (%s MB)" $((size / 1048576)); fi
    for try in 1 2; do
        [ "$(size_of "$rar.part")" = "$size" ] && break
        "$app/curl" -fsSL -C - --cacert "$app/cacert.pem" --connect-timeout 20 --retry 3 --retry-delay 5 \
            --speed-limit 1024 --speed-time 60 -o "$rar.part" "$url" 2>> "$log" &
        pid=$!
        while kill -0 $pid 2>/dev/null; do
            echo "P $(size_of "$rar.part") $size"
            sleep 1
        done
        wait $pid
        rc=$?
        echo "curl $1: $rc" >> "$log"
        # 33: no byte ranges, so it starts over
        [ $rc = 33 ] && rm -f "$rar.part" && continue
        break
    done
    [ "$(size_of "$rar.part")" = "$size" ] ||
        fail "Couldn't download the CD: is the console on the internet? It goes on from where it stopped next time"
    say S "Checking the download"
    if [ "$(md5sum "$rar.part" | cut -d ' ' -f 1)" != "$md5" ]; then
        rm -f "$rar.part"
        fail "The file downloaded isn't EA's CD, so it was deleted"
    fi
    mv "$rar.part" "$rar"
}

# what the setup screen's bar expects of each step, in seconds
plan() {
    printf G
    for sub in allied soviet; do
        f=$(echo "$cds" | sed -n "s/^$sub //p" | head -n 1)
        case $f in
            *.[iI][sS][oO]) printf ' 60' ;;
            ?*) printf ' 120' ;;
            *) eval "url=\$URL_$sub"
               case " $get " in *" $sub "*) [ -f "$dl/$(basename "$url")" ] && printf ' 120' || printf ' 300 40 120' ;; esac ;;
        esac
    done
    echo
}

# the CDs not copied yet, from HOME or downloaded; a demo only when there is nothing else
import() {
    say T "Command & Conquer: Red Alert"
    say U "Getting the game ready"
    say S "Looking for Red Alert in HOME"
    echo "$cds" >&2
    plan
    for sub in allied soviet; do
        has_cd $sub && continue
        f=$(echo "$cds" | sed -n "s/^$sub //p" | head -n 1)
        if [ -n "$f" ]; then
            copy_cd $sub "$f"
            say I "%s isn't needed any more and can be deleted" "$(basename "$f")"
        else
            case " $get " in *" $sub "*) download_cd $sub; copy_cd $sub "$rar"; rm -f "$rar" ;; esac
        fi
    done
    if ! ready; then
        demo=$(find_demo)
        [ -n "$demo" ] || fail "No Red Alert in HOME. Copy EA's CDs (RedAlert1_AlliedDisc.rar and RedAlert1_SovietDisc.rar, or their ISO images) or the demo (ra95demo.zip) to HOME and open Red Alert again"
        room 30
        say S "Copying the demo"
        rm -rf "$data/demo"
        unzip -o -q "$demo" ra95demo/INSTALL/REDALERT.MIX ra95demo/INSTALL/MAIN.MIX -d "$data/demo" &&
            [ -f "$data/demo/ra95demo/INSTALL/MAIN.MIX" ] ||
            fail "The game could not be copied: is %s whole?" "$(basename "$demo")"
        mv "$data/demo/ra95demo/INSTALL/REDALERT.MIX" "$data/demo/ra95demo/INSTALL/MAIN.MIX" "$data/"
        rm -rf "$data/demo"
    fi
    say D "Ready: starting the game"
}

# the download's question, first or to finish it: true when the player says Download (and so takes EA's licence)
ask_download() {
    while :; do
        {
            say T "Command & Conquer: Red Alert"
            say U "Getting the game ready"
            if [ "$1" = first ]; then
                say I "EA gave Red Alert away in 2008. Its licence lets you install and play your own copy, but not share it, so this app comes without the game. It can download your own copy of EA's two CDs (about 1 GB), from EA's release as the Internet Archive keeps it."
                say I "The console needs the internet over the USB cable (network mode, with a phone or a computer sharing its connection). Downloading the CDs means you take EA's licence."
                say Q "Cancel|Read the licence|Download"
            else
                say I "The download of EA's CDs didn't finish. Download what is missing now?"
                say Q "Later|Download"
            fi
            say W "Left and right choose, A takes it"
        } | "$app/setup" "$font" > /dev/null
        choice=$?
        if [ "$1" != first ]; then
            [ $choice = 1 ]
            return
        fi
        case $choice in
            1) { say T "Command & Conquer: Red Alert"; say U "EA's licence for Red Alert"; say L "$app/EA-EULA.txt"
                 say W "Up and down scroll, A or B go back"; } | "$app/setup" "$font" > /dev/null ;;
            2) mkdir -p "$dl" && date > "$dl/accepted"; return 0 ;;
            *) return 1 ;;
        esac
    done
}

date > "$log"
# a full look through HOME only before the first game; afterwards only HOME's top, for the other CD
cds=
if ! ready; then
    cds=$(find_cds deep)
elif ! has_cd allied || ! has_cd soviet; then
    cds=$(find_cds top)
    for sub in allied soviet; do has_cd $sub && cds=$(echo "$cds" | grep -v "^$sub "); done
fi
# with no CD in HOME, the download: offered before the first game, and again while one the player chose is missing
get=
if [ -z "$cds" ] && can_download; then
    missing=$(for sub in allied soviet; do has_cd $sub || printf '%s ' $sub; done)
    if ! ready; then
        ask_download first && get=$missing
    elif [ -n "$missing" ] && [ -f "$dl/accepted" ]; then
        ask_download rest && get=$missing
    fi
fi
if ! ready || [ -n "$cds" ] || [ -n "$get" ]; then
    import 2>> "$log" | tee -a "$log" | "$app/setup" "$font" > /dev/null
    ready || exit 1
fi

# the engine reads its settings from its user folder, which is also where the game's files are
ini=$data/REDALERT.INI
[ -f "$ini" ] || printf '[Paths]\nDataPath=%s\n\n[Video]\nWidth=640\nHeight=480\n' "$data" > "$ini"
# the gamepad is off unless the INI turns it on, and the engine writes its own value back
if ! grep -qx 'ControllerEnabled=yes' "$ini"; then
    awk '{ sub(/\r$/, "") } /^\[/ { mouse = ($0 == "[Mouse]") } mouse && /^ControllerEnabled=/ { next } { print }
        $0 == "[Mouse]" { print "ControllerEnabled=yes"; done = 1 }
        END { if (!done) printf "\n[Mouse]\nControllerEnabled=yes\n" }' "$ini" > "$ini.new" && mv "$ini.new" "$ini"
fi
grep -E "MemTotal|MemAvailable" /proc/meminfo >> "$log"
exec "$app/vanillara" >> "$log" 2>&1
