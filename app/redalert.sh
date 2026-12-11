#!/bin/sh
# Red Alert on Vanilla Conquer, the App Installer's app. Its first start copies the game's files from HOME (the CD
# images EA gave away in 2008, or the demo's zip) into the engine's own folder, HOME/.config/vanilla-conquer/vanillara,
# where its settings and the saves are too: an uninstall keeps them. Log: HOME/logs/redalert.log.
app=$(pwd)
data=$HOME/.config/vanilla-conquer/vanillara
log=$HOME/logs/redalert.log
mkdir -p "$data" "$HOME/logs"

# the Portuguese is here, not in goodluckOS's pt-BR.lang, so that the app brings its messages' translation
LANGUAGE=$(sed -n 's/^language=//p' "$HOME/.config/puppy/settings" 2>/dev/null | tail -n 1)
translate() {
    [ "$LANGUAGE" = pt-BR ] || return 0
    awk -v key="$1" 'index($0, key " = ") == 1 { print substr($0, length(key) + 4); exit }' <<'LANG'
Getting the game ready = Preparando o jogo
Looking for Red Alert in HOME = Procurando o Red Alert na HOME
No Red Alert in HOME. Copy the game's CD images (CD1_ALLIED_DISC.ISO, CD2_SOVIET_DISC.ISO) or the demo (ra95demo.zip) to HOME and open Red Alert again = Nenhum Red Alert na HOME. Copie as imagens dos CDs do jogo (CD1_ALLIED_DISC.ISO, CD2_SOVIET_DISC.ISO) ou a demo (ra95demo.zip) para a HOME e abra o Red Alert de novo
Not enough room in HOME: %s MB free, %s MB needed = Falta espaço na HOME: %s MB livres, %s MB necessários
Copying the Allied CD (about a minute) = Copiando o CD dos Aliados (cerca de um minuto)
Copying the Soviet CD (about a minute) = Copiando o CD dos Soviéticos (cerca de um minuto)
Copying the demo = Copiando a demo
The game could not be copied: is %s whole? = Não deu para copiar o jogo: %s está inteiro?
%s isn't needed any more and can be deleted = %s não é mais necessário e pode ser apagado
Ready: starting the game = Pronto: abrindo o jogo
Press any button to go back = Aperte qualquer botão para voltar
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

# the CD images in HOME, a line each: allied|soviet <iso>, by their volume labels; HOME's top only when deep is 0
find_cds() {
    depth=4
    [ "$1" = deep ] || depth=1
    find "$HOME" -maxdepth $depth \( -path "$HOME/.*" -o -path "$HOME/apps" \) -prune -o -type f \
            -name '*.[iI][sS][oO]' -print 2>/dev/null |
    while IFS= read -r f; do
        case $("$app/isoextract" "$f" 2>/dev/null) in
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

# isoextract's percentages as the setup screen's progress
progress() { awk '{ print "P " $1 " 100"; fflush() }'; }

# one CD: its REDALERT.MIX (the same on both) and its MAIN.MIX in allied/ or soviet/; the demo's files go
copy_cd() {
    room 500
    if [ "$1" = allied ]; then say S "Copying the Allied CD (about a minute)"; else say S "Copying the Soviet CD (about a minute)"; fi
    echo "G 60"
    mkdir -p "$data/$1"
    "$app/isoextract" "$2" INSTALL/REDALERT.MIX "$data/REDALERT.MIX.part" > /dev/null &&
        "$app/isoextract" "$2" MAIN.MIX "$data/$1/MAIN.MIX.part" | progress &&
        [ -f "$data/$1/MAIN.MIX.part" ] || fail "The game could not be copied: is %s whole?" "$(basename "$2")"
    mv "$data/REDALERT.MIX.part" "$data/REDALERT.MIX"
    mv "$data/$1/MAIN.MIX.part" "$data/$1/MAIN.MIX"
    rm -f "$data/MAIN.MIX"
    say I "%s isn't needed any more and can be deleted" "$(basename "$2")"
}

copy_demo() {
    room 30
    say S "Copying the demo"
    rm -rf "$data/demo"
    unzip -o -q "$1" ra95demo/INSTALL/REDALERT.MIX ra95demo/INSTALL/MAIN.MIX -d "$data/demo" &&
        [ -f "$data/demo/ra95demo/INSTALL/MAIN.MIX" ] || fail "The game could not be copied: is %s whole?" "$(basename "$1")"
    mv "$data/demo/ra95demo/INSTALL/REDALERT.MIX" "$data/demo/ra95demo/INSTALL/MAIN.MIX" "$data/"
    rm -rf "$data/demo"
}

has_cd() { [ -f "$data/$1/MAIN.MIX" ]; }
ready() { [ -f "$data/REDALERT.MIX" ] && { has_cd allied || has_cd soviet || [ -f "$data/MAIN.MIX" ]; }; }

# the CDs not copied yet; a demo only when there is nothing else
import() {
    say T "Command & Conquer: Red Alert"
    say U "Getting the game ready"
    say S "Looking for Red Alert in HOME"
    echo "$cds" >&2
    for sub in allied soviet; do
        iso=$(echo "$cds" | sed -n "s/^$sub //p" | head -n 1)
        [ -z "$iso" ] || has_cd $sub || copy_cd $sub "$iso"
    done
    if ! ready; then
        demo=$(find_demo)
        [ -n "$demo" ] || fail "No Red Alert in HOME. Copy the game's CD images (CD1_ALLIED_DISC.ISO, CD2_SOVIET_DISC.ISO) or the demo (ra95demo.zip) to HOME and open Red Alert again"
        copy_demo "$demo"
    fi
    say D "Ready: starting the game"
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
if ! ready || [ -n "$cds" ]; then
    import 2>> "$log" | tee -a "$log" | "$app/setup" "$app/fonts/PixelifySans.ttf" > /dev/null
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
