#!/bin/bash

# change pwd to the directory the script is in
cd "$(dirname -- $(realpath -- $0))"

log() {
	case "$1" in
		err|error) LOG_LABEL='\033[1;38;5;9m-> ERROR:\033[0m '; shift ;;
		warn|warning) LOG_LABEL='\033[1;38;5;11m-> WARNING:\033[0m '; shift ;;
		ok) LOG_LABEL='\033[1;38;5;10m->\033[0m '; shift ;;
		info|*) LOG_LABEL='\033[1m->\033[0m '; shift ;;
	esac

	[[ "$TERM" != 'dumb' ]] && echo -en "${LOG_LABEL}" >&2
	echo -e "$@" >&2
	unset LOG_LABEL
}

# Parse flags
[[ $# -gt 0 ]] && while [[ $# -gt 0 ]]; do
	case "$1" in
		--aur) aur_mode=1 noRefresh=1 ;;
		-h|--help|help) show_help=1 ;;
		-u|--uninstall) uninstall=1 ;; # i still haven't implemented this lmao
		-s|--init-prefix) initPrefix=1 ;;
		-I|--no-icons) noIcons=1 ;;
		-R|--no-refresh) noRefresh=1 ;;
		-p|--prefix) shift; pfx="$(realpath -- $1)" ;;
		-g|--games)
			shift
			[[ -z "$1" ]] && {
				log error "No games specified"
				echo 'Allowed IDs are: iidx, sdvx, ddr, gitadora, nostalgia, popn, bombergirl'
				exit 1
			}
			declare -a toInstall=( )
			counter=1
			while true; do
				id="$(cut -d',' -f${counter} <(echo "$1"))"
				[[ -z "$id" ]] && break

				case "$id" in
					iidx|beatmania|infinitas) toInstall+=( 'iidx' ) ;;
					sdvx|exceed-gear|sdvx-exceedgear) toInstall+=( 'sdvx' ) ;;
					ddr|ddr-gp|dancedancerevolution) toInstall+=( 'ddr' ) ;;
					gitadora) toInstall+=( 'gitadora' ) ;;
					nostalgia|ノスタルジア) toInstall+=( 'nostalgia' ) ;;
					popn|popn-music) toInstall+=( 'popn' ) ;;
					bombergirl|bomber-girl|bonga|ボンバーガール) toInstall+=( 'bombergirl' ) ;;
					*)
						log error "Unknown game: $id"
						exit 1
						;;
				esac

				if [[ "$1" =~ \, ]]; then
					counter=$(( $counter + 1 ))
				else
					break
				fi
			done

			unset id counter
			;;
		--*|-*|*)
			log error "Unrecognized command/flag: $1"
			exit 1
			;;
	esac
	shift
done

if [[ "$show_help" -eq 1 ]]; then
cat <<EOF
Konaste Linux - install.sh Help:

  -g|--games        Declare what games to install
                    (This installs ALL games by default if not specified)
  -h|--help         Show this message
  -I|--no-icons     Do not include icons
  -R|--no-refresh   Do not refresh the .desktop and MimeType databases
  -p|--prefix       Installs all files to a certain directory
  -s|--init-prefix  Initializes the Wineprefix after installation
  -u|--uninstall    Uninstalls Konaste Linux (NOT IMPLEMENTED!)

Multiple games can be specified for installation, separated by commas (,).
example: ./install.sh -g 'iidx,sdvx'

EOF
	exit 0
fi

if [[ $TERM == 'dumb' && $aur_mode != 1 ]]; then
	log error "Run this script in a terminal emulator."
	if [[ $(command -v zenity) ]]; then
		zenity --error \
			--title "Konaste Linux" \
			--width 400 \
			--text "This script must be ran within a terminal emulator."
	fi

	exit 1
fi

# Check if $pfx is filled
if [[ -z "$pfx" ]]; then
	if [[ $EUID -eq 0 ]]; then
		# Install to /usr
		pfx='/usr'
	else
		# Install to /home/<you>/.local
		pfx="$HOME/.local"
	fi
else
	if [[ ! -e "${pfx}" ]]; then
		mkdir -p "${pfx}"
		if [[ $? -ne 0 ]]; then
			log error "Failed to create directories at ${pfx}"
			exit 1
		fi
	else
		if [[ $EUID -ne 0 ]]; then
			if [[ ! -r "${pfx}" ]]; then
				log error "You do not have permission to read from ${pfx}"
				exit 1
			elif [[ ! -w "${pfx}" ]]; then
				log error "You do not have permission to write to ${pfx}"
				exit 1
			fi
		fi
	fi
fi

if [[ ! -d icons ]]; then
	log warning "Icon directory not found!"
	noIcons=1
fi

# just install every game
if [[ -z "${toInstall}" ]]; then
	declare -a toInstall=( 'iidx' 'sdvx' 'ddr' 'gitadora' 'nostalgia' 'popn' 'bombergirl' )
fi

echo "Setting pfx to ${pfx}"
binDir="${pfx}/bin"
appDir="${pfx}/share/applications"
iconDir="${pfx}/share/icons/hicolor"
mimeDir="${pfx}/share/mime"
#manDir="${pfx}/share/man"

mkdir -p "${binDir}"
mkdir -p "${appDir}"
mkdir -p "${iconDir}"
mkdir -p "${mimeDir}"/packages
#mkdir -p "${manDir}"/man{1,6}

for g in "${toInstall[@]}"; do
	case "$g" in
		iidx)
			gameName="beatmania IIDX INFINITAS"
			iconAppsName='infinitas.png'
			iconMimeName='x-scheme-handler-bm2dxinf.png'
			mimeName='x-scheme-handler-bm2dxinf.xml'
			uri='bm2dxinf' # look at how special you are
			desktopName='infinitas.desktop'
			scriptName='infinitas'
			iconSizes=( 16 32 64 128 256 )
			;;
		sdvx)
			gameName="SOUND VOLTEX EXCEED GEAR コナステ"
			iconAppsName='sdvx.png'
			iconMimeName='x-scheme-handler-konaste.sdvx.png'
			mimeName='x-scheme-handler-konaste.sdvx.xml'
			uri='konaste.sdvx'
			desktopName='sdvx.desktop'
			scriptName='sdvx'
			iconSizes=( 16 32 64 128 256 )
			;;
		ddr)
			gameName="DanceDanceRevolution GRAND PRIX"
			iconAppsName='ddr-grandprix.png'
			iconMimeName='x-scheme-handler-konaste.ddr.png'
			mimeName='x-scheme-handler-konaste.ddr.xml'
			uri='konaste.ddr'
			desktopName='ddr-grandprix.desktop'
			scriptName='ddr-grandprix'
			iconSizes=( 16 24 32 48 64 128 256 )
			;;
		gitadora)
			gameName="GITADORA コナステ"
			iconAppsName='gitadora.png'
			iconMimeName='x-scheme-handler-konaste.gitadora.png'
			mimeName='x-scheme-handler-konaste.gitadora.xml'
			uri='konaste.gitadora'
			desktopName='gitadora.desktop'
			scriptName='gitadora'
			iconSizes=( 16 24 32 48 64 128 256 )
			;;
		nostalgia)
			gameName="ノスタルジア"
			iconAppsName='nostalgia.png'
			iconMimeName='x-scheme-handler-konaste.nostalgia.png'
			mimeName='x-scheme-handler-konaste.nostalgia.xml'
			uri='konaste.nostalgia'
			desktopName='nostalgia.desktop'
			scriptName='nostalgia'
			iconSizes=( 16 32 64 128 256 )
			;;
		popn)
			gameName="pop'n music Lively"
			iconAppsName='popn-lively.png'
			iconMimeName='x-scheme-handler-konaste.popn-music.png'
			mimeName='x-scheme-handler-konaste.popn-music.xml'
			uri='konaste.popn-music'
			desktopName='popn-lively.desktop'
			scriptName='popn-lively'
			iconSizes=( 16 32 64 128 256 )
			;;
		bombergirl)
			gameName="ボンバーガール"
			iconAppsName='bombergirl.png'
			iconMimeName='x-scheme-handler-konaste.bomber-girl.png'
			mimeName='x-scheme-handler-konaste.bomber-girl.xml'
			uri='konaste.bomber-girl'
			desktopName='bombergirl.desktop'
			scriptName='bombergirl'
			iconSizes=( 16 32 64 128 256 )
			;;
	esac

	log info "Installing ${gameName} (${g})..."
	# Install icons (only available in archive)
	# I'm unsure if I can add the icons to the GitHub repo, so if you just cloned
	# the repository, then the icon directory will not be found.
	[[ "$noIcons" -ne 1 ]] && for i in "${iconSizes[@]}"; do
		install -Dm644 icons/"${i}"x"${i}"/"$iconAppsName" "${iconDir}/${i}x${i}/apps/${iconAppsName}"
		install -Dm644 icons/"${i}"x"${i}"/"$iconAppsName" "${iconDir}/${i}x${i}/mimetypes/${iconMimeName}"
	done
	unset i iconAppsName iconMimeName

	_mimeName="${mimeName##*-}"
	# Generate .desktop entry
	echo "Generating .desktop entry..." >&2
cat > "${desktopName}" <<EOF
[Desktop Entry]
Name=${gameName}
Type=Application
Categories=Game
MimeType=x-scheme-handler/${_mimeName%.xml};
Icon=${scriptName}
EOF
	if [[ $aur_mode -eq 1 ]]; then
		echo "Exec=${scriptName} %u" >> "${desktopName}"
	else
		echo "Exec=${binDir}/${scriptName} %u" >> "${desktopName}"
	fi

	# Generate MIME entry
	echo "Generating MimeType entry..." >&2
cat > "${mimeName}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
    <mime-type type="x-scheme-handler/${uri}">
        <comment>${gameName} Launcher</comment>
        <icon name="x-scheme-handler-${uri}"/>
        <glob-deleteall>
        <glob pattern="${uri}://*"/>
    </mime-type>
</mime-info>
EOF

	# Generate scriptlet
	echo "Generating scriptlet..." >&2
cat > "${scriptName}" <<EOF
#!/usr/bin/env bash
exec ${binDir}/konaste ${g} "\$@"
EOF
	install -Dm644 "${desktopName}" "${appDir}"/"${desktopName}"
	install -Dm644 "${mimeName}" "${mimeDir}"/packages/"${mimeName}"
	install -Dm755 "${scriptName}" "${binDir}/${scriptName}"

	rm "${desktopName}" "${mimeName}" "${scriptName}"

	unset desktopName mimeName _mimeName scriptName
done

# Install the script and its man page
log info "Installing konaste script..."
[[ ! -e "${binDir}/konaste" ]] && install -Dm755 konaste "${binDir}/konaste"
#install -Dm644 src/man/konaste.1 "${manDir}/man1/konaste.1"

if [[ "$noRefresh" -ne 1 ]]; then
	update-desktop-database "${appDir}"
	update-mime-database "${mimeDir}"
	gtk-update-icon-cache
	#mandb -u 2>/dev/null
else
	if [[ $aur_mode -ne 1 ]]; then
		log warning "Not updating desktop/mime databases"
	fi
fi

[[ $aur_mode -ne 1 ]] && log ok "Konaste Linux installation completed!" || true
if [[ ! $(grep -q "${binDir}" <<< "${PATH}") ]]; then
	log info "\033[1mTIP:\033[0m Add ${binDir} to your PATH environment variable for easy access to the Konaste script!"
else
	if [[ $initPrefix -eq 1 ]]; then
		"$(command -v konaste)" init; exit $?
	fi
fi
exit 0
